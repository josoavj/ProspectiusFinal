import 'package:flutter_test/flutter_test.dart';
import 'package:prospectius/services/backup_service.dart';

void main() {
  group('toSqlLiteral', () {
    test('writes NULL, numbers and booleans as is', () {
      expect(toSqlLiteral(null), 'NULL');
      expect(toSqlLiteral(42), '42');
      expect(toSqlLiteral(true), 'true');
    });

    test('escapes a trailing backslash so the string stays closed', () {
      expect(toSqlLiteral(r'C:\docs\'), r"'C:\\docs\\'");
    });

    test('doubles single quotes', () {
      expect(toSqlLiteral("l'agence"), "'l''agence'");
    });

    test('writes dates as UTC MySQL datetimes without the Z suffix', () {
      final date = DateTime.utc(2026, 3, 9, 14, 5, 7);
      expect(toSqlLiteral(date), "'2026-03-09 14:05:07'");
    });
  });
}
