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
  late MockMySQLService mysql;
  late AuthRepositoryImpl repository;

  void stubQuery(String sqlPart, List<Map<String, dynamic>> data) {
    when(() => mysql.query(any(that: contains(sqlPart)), any()))
        .thenAnswer((_) async => _rows(data));
  }

  setUp(() {
    mysql = MockMySQLService();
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
    stubQuery('JOIN AdminRecovery', []);

    await expectLater(
      repository.resetPasswordWithRecoveryCode('a@b.co', 'CODE', 'Secret#123'),
      throwsA(_authError('INVALID_RECOVERY')),
    );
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
