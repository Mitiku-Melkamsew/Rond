import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/text/name_casing.dart';

void main() {
  group('NameCasing (USR-1)', () {
    test(
      'USR-1 normalizeForDb and joinForDb trim, collapse spaces, and lowercase',
      () {
        expect(NameCasing.normalizeForDb('  Adane   Kebede '), 'adane kebede');
        expect(NameCasing.joinForDb(' ADANE ', '  keBeDe '), 'adane kebede');
        expect(NameCasing.joinForDb(' adane ', ''), 'adane');
      },
    );

    test(
      'USR-1 titleCase formats multi-word names and place names consistently',
      () {
        expect(NameCasing.titleCase('adane kebede'), 'Adane Kebede');
        expect(NameCasing.titleCase('  NORTH   GATE 1 '), 'North Gate 1');
        expect(NameCasing.titleCase(''), '');
      },
    );

    test('USR-1 splitName extracts first and last name cleanly', () {
      expect(NameCasing.splitName('Adane Kebede'), (
        firstName: 'Adane',
        lastName: 'Kebede',
      ));
      expect(NameCasing.splitName('Sara'), (firstName: 'Sara', lastName: ''));
      expect(NameCasing.splitName('  Abel  Tesfaye  Bekele '), (
        firstName: 'Abel',
        lastName: 'Tesfaye Bekele',
      ));
    });

    test(
      'USR-1 predictInitialPassword generates predictable >=6 char password from first name and phone',
      () {
        expect(
          NameCasing.predictInitialPassword(
            firstName: 'Adane',
            phone: '0911-22-3344',
          ),
          'adane3344',
        );
        expect(
          NameCasing.predictInitialPassword(
            firstName: 'Li',
            phone: '0911223344',
          ),
          'li3344',
        );
        expect(
          NameCasing.predictInitialPassword(
            firstName: 'A',
            phone: '0911223344',
          ),
          'a23344',
        );
        expect(
          NameCasing.predictInitialPassword(firstName: '', phone: '0911223344'),
          '223344',
        );
      },
    );
  });
}
