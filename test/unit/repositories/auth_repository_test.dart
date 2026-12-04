import 'package:bcrypt/bcrypt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mysql1/mysql1.dart';
import 'package:prospectius/data/repositories/auth_repository_impl.dart';
import 'package:prospectius/services/mysql_service.dart';
import 'package:prospectius/utils/exception_handler.dart';

class MockMySQLService extends Mock implements MySQLService {}

class MockResult extends Mock implements Result {}

class MockResultRow extends Mock implements ResultRow {}

class MockTransactionContext extends Mock implements TransactionContext {}

class TransactionalMySQLService extends MockMySQLService {
  TransactionalMySQLService(this.ctx);

  final TransactionContext ctx;

  @override
  Future<T?> transaction<T>(Future<T> Function(TransactionContext) block) =>
      block(ctx);
}

String _fastHash(String value) =>
    BCrypt.hashpw(value, BCrypt.gensalt(logRounds: 4));

Result _rows(List<Map<String, dynamic>> data) {
  final rows = data.map((map) {
    final row = MockResultRow();
    when(() => row[any()])
        .thenAnswer((inv) => map[inv.positionalArguments.first]);
    when(() => row.toColumnMap()).thenReturn(map);
    return row;
  }).toList();
  final result = MockResult();
  when(() => result.isEmpty).thenReturn(rows.isEmpty);
  when(() => result.isNotEmpty).thenReturn(rows.isNotEmpty);
  if (rows.isNotEmpty) when(() => result.first).thenReturn(rows.first);
  return result;
}

Matcher _authError(String code) =>
    isA<AuthException>().having((e) => e.code, 'code', code);

void main() {
  late MockTransactionContext ctx;
  late MockMySQLService mysql;
  late AuthRepositoryImpl repository;

  void stubQuery(String sqlPart, List<Map<String, dynamic>> data) {
    when(() => mysql.query(any(that: contains(sqlPart)), any()))
        .thenAnswer((_) async => _rows(data));
  }

  void stubTxQuery(String sqlPart, List<Map<String, dynamic>> data) {
    when(() => ctx.query(any(that: contains(sqlPart)), any()))
        .thenAnswer((_) async => _rows(data));
  }

  setUp(() {
    ctx = MockTransactionContext();
    mysql = TransactionalMySQLService(ctx);
    repository = AuthRepositoryImpl(mysql);
  });

  test('last admin cannot be demoted', () async {
    stubQuery('SELECT COUNT(*) AS total FROM Account', [
      {'total': 1}
    ]);
    stubQuery('SELECT type_compte FROM Account', [
      {'type_compte': 'Administrateur'}
    ]);

    await expectLater(
      repository.updateAccountRole(1, 'Utilisateur'),
      throwsA(_authError('LAST_ADMIN')),
    );
    verifyNever(() => mysql.query(any(that: startsWith('UPDATE')), any()));
  });

  test('used recovery code is rejected', () async {
    // used_at IS NOT NULL : la requête filtrée ne renvoie aucune ligne.
    stubTxQuery('JOIN AdminRecovery', []);

    await expectLater(
      repository.resetPasswordWithRecoveryCode('a@b.co', 'CODE', 'Secret#123'),
      throwsA(_authError('INVALID_RECOVERY')),
    );
    verifyNever(() => ctx.query(any(that: startsWith('UPDATE')), any()));
  });

  group('recovery code reset', () {
    final adminRow = {
      'id_compte': 1,
      'email': 'a@b.co',
      'username': 'admin',
      'type_compte': 'Administrateur',
      'code_hash': _fastHash('GOOD-CODE'),
    };

    test('valid code resets password and consumes code', () async {
      stubTxQuery('JOIN AdminRecovery', [adminRow]);
      // ' SET ' et non 'UPDATE' : le SELECT contient « FOR UPDATE ».
      stubTxQuery(' SET ', []);

      final account = await repository.resetPasswordWithRecoveryCode(
          'a@b.co', 'GOOD-CODE', 'Secret#123');

      expect(account.id, 1);
      final passwordUpdate = verify(() => ctx.query(
          any(that: startsWith('UPDATE Account SET password')),
          captureAny())).captured.single as List;
      expect(
          BCrypt.checkpw('Secret#123', passwordUpdate.first as String), isTrue);
      expect(passwordUpdate.last, 1);
      verify(() =>
              ctx.query(any(that: contains('SET used_at = NOW()')), ['a@b.co']))
          .called(1);
    });

    test('wrong code is rejected without any write', () async {
      stubTxQuery('JOIN AdminRecovery', [adminRow]);

      await expectLater(
        repository.resetPasswordWithRecoveryCode(
            'a@b.co', 'BAD-CODE', 'Secret#123'),
        throwsA(_authError('INVALID_RECOVERY')),
      );
      verifyNever(() => ctx.query(any(that: startsWith('UPDATE')), any()));
    });
  });

  group('recovery code regeneration', () {
    final adminRow = {
      'id_compte': 1,
      'email': 'a@b.co',
      'password': _fastHash('admin-pass'),
      'recovery_id': 3,
    };

    test('stores the hash of the returned code and reactivates it', () async {
      stubQuery('LEFT JOIN AdminRecovery', [adminRow]);
      stubQuery('UPDATE AdminRecovery', []);

      final code =
          await repository.regenerateAdminRecoveryCode('a@b.co', 'admin-pass');

      final params = verify(() =>
              mysql.query(any(that: contains('used_at = NULL')), captureAny()))
          .captured
          .single as List;
      expect(BCrypt.checkpw(code, params.first as String), isTrue);
      expect(params.last, 3);
    });

    test('requires the admin password', () async {
      stubQuery('LEFT JOIN AdminRecovery', [adminRow]);

      await expectLater(
        repository.regenerateAdminRecoveryCode('a@b.co', 'wrong'),
        throwsA(_authError('INVALID_ADMIN_PASSWORD')),
      );
      verifyNever(
          () => mysql.query(any(that: contains('AdminRecovery SET')), any()));
      verifyNever(() => mysql.query(any(that: startsWith('INSERT')), any()));
    });
  });

  group('first admin', () {
    const data = {
      'nom': 'RAKOTO',
      'prenom': 'Jean',
      'email': 'a@b.co',
      'username': 'admin',
      'password': 'Secret#123',
    };

    test('gets a 24-char code stored hashed', () async {
      stubTxQuery('COUNT(*)', [
        {'total': 0}
      ]);
      stubTxQuery('INSERT', []);

      final code = await repository.createFirstAdmin(data);

      expect(code, hasLength(24));
      final params = verify(() => ctx.query(
              any(that: contains('INSERT INTO AdminRecovery')), captureAny()))
          .captured
          .single as List;
      expect(params.first, 'a@b.co');
      expect(BCrypt.checkpw(code, params.last as String), isTrue);
    });

    test('is refused when accounts already exist', () async {
      stubTxQuery('COUNT(*)', [
        {'total': 1}
      ]);

      await expectLater(
        repository.createFirstAdmin(data),
        throwsA(_authError('ADMIN_ALREADY_INITIALIZED')),
      );
      verifyNever(() => ctx.query(any(that: startsWith('INSERT')), any()));
    });
  });

  test('deleting an account deactivates it instead of deleting it', () async {
    stubQuery('SELECT type_compte FROM Account', [
      {'type_compte': 'Utilisateur'}
    ]);
    stubQuery('UPDATE Account', []);

    await repository.deleteAccount(7);

    verify(() => mysql.query(
          any(that: contains('SET is_active = 0')),
          ['Utilisateur', 7],
        )).called(1);
    verifyNever(() => mysql.query(any(that: contains('DELETE')), any()));
  });

  test('unknown user and wrong password give the same error', () async {
    stubQuery('WHERE username = ?', []);
    await expectLater(
      repository.authenticate('ghost', 'whatever'),
      throwsA(_authError('INVALID_CREDENTIALS')),
    );

    final hash = BCrypt.hashpw('right-password', BCrypt.gensalt(logRounds: 4));
    stubQuery('WHERE username = ?', [
      {'id_compte': 1, 'username': 'jean', 'password': hash}
    ]);
    await expectLater(
      repository.authenticate('jean', 'wrong-password'),
      throwsA(_authError('INVALID_CREDENTIALS')),
    );
  });
}
