import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:prospectius/data/repositories/prospect_repository_impl.dart';
import 'package:prospectius/models/prospect.dart';
import 'package:prospectius/services/mysql_service.dart';
import 'package:mysql1/mysql1.dart';
import 'package:prospectius/utils/exception_handler.dart';

class MockMySQLService extends Mock implements MySQLService {}

class MockResults extends Mock implements Result {}

class MockResultRow extends Mock implements ResultRow {}

class MockTransactionContext extends Mock implements TransactionContext {}

/// Exécute le bloc de transaction directement sur le contexte simulé.
class FakeConnection extends Fake implements MySqlConnection {
  FakeConnection(this.ctx);

  final TransactionContext ctx;

  @override
  Future<T?> transaction<T>(
    Future<T> Function(TransactionContext) queryBlock, {
    Function(Object)? onError,
  }) =>
      queryBlock(ctx);
}

void main() {
  late ProspectRepositoryImpl repository;
  late MockMySQLService mockMySQL;

  setUp(() {
    mockMySQL = MockMySQLService();
    repository = ProspectRepositoryImpl(mockMySQL);
  });

  group('ProspectRepository Tests', () {
    test('getProspects should return list from database', () async {
      final mockRow = MockResultRow();
      final mockResults = MockResults();

      final rowData = {
        'id_prospect': 1,
        'nomp': 'Doe',
        'prenomp': 'John',
        'email': 'john@doe.com',
        'telephone': '123',
        'adresse': 'St',
        'type': 'particulier',
        'status': 'nouveau',
        'creation': DateTime.now().toIso8601String(),
        'date_update': DateTime.now().toIso8601String(),
        'assignation': 1,
      };

      when(() => mockRow.toColumnMap()).thenReturn(rowData);
      when(() => mockRow[any()])
          .thenAnswer((inv) => rowData[inv.positionalArguments[0]]);

      // Stubbing map since Results is an Iterable
      when(() => mockResults.map<Prospect>(any())).thenAnswer((invocation) {
        final fn =
            invocation.positionalArguments[0] as Prospect Function(ResultRow);
        return [fn(mockRow)];
      });

      when(() => mockMySQL.query(any(), any()))
          .thenAnswer((_) async => mockResults);

      final result = await repository.getProspects(1, 'Utilisateur');

      expect(result.length, 1);
      expect(result.first.nom, 'Doe');
    });

    test('updateProspect rejects a stale version', () async {
      final ctx = MockTransactionContext();
      final row = MockResultRow();
      final versionResult = MockResults();
      when(() => row['version']).thenReturn(3);
      when(() => versionResult.isNotEmpty).thenReturn(true);
      when(() => versionResult.first).thenReturn(row);
      when(() => ctx.query(any(that: contains('SELECT version')), any()))
          .thenAnswer((_) async => versionResult);
      when(() => mockMySQL.getConnection()).thenReturn(FakeConnection(ctx));

      await expectLater(
        repository.updateProspect(
          1,
          {'nomp': 'Doe', 'userId': 1, 'version': 2},
        ),
        throwsA(isA<DatabaseException>()
            .having((e) => e.code, 'code', 'OPTIMISTIC_LOCK_ERROR')),
      );
      verifyNever(() => ctx.query(any(that: startsWith('UPDATE')), any()));
    });

    test('updateProspect requires the author', () async {
      await expectLater(
        repository.updateProspect(1, {'nomp': 'Doe'}),
        throwsA(isA<ValidationException>()
            .having((e) => e.code, 'code', 'MISSING_AUTHOR')),
      );
      verifyNever(() => mockMySQL.getConnection());
    });
  });
}
