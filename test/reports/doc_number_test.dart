import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/data/models/business_details.dart';
import 'package:sitepay/features/reports/documents/doc_number.dart';

void main() {
  group('document numbers are deterministic', () {
    test('same record → same number, different record → different', () {
      final a = docNumber('RCP', '2026-12-20', 'rec-1');
      expect(docNumber('RCP', '2026-12-20', 'rec-1'), a);
      expect(a, matches(RegExp(r'^RCP-20261220-[0-9A-Z]{4}$')));
      expect(docNumber('RCP', '2026-12-20', 'rec-2'), isNot(a));
      expect(docNumber('RCP', '2026-12-21', 'rec-1'), isNot(a));
      expect(docNumber('WPR', '2026-12-20', 'rec-1'), isNot(a));
    });

    test('stable hash (golden values: must never change between releases)', () {
      expect(stableHash(''), 0x811c9dc5);
      expect(stableHash('a'), 0xe40c292c);
      expect(docNumber('RCP', '2026-12-20', 'abc'), docNumber('RCP', '2026-12-20', 'abc'));
    });

    test('short codes avoid look-alike letters', () {
      for (var i = 0; i < 500; i++) {
        final c = shortCode('seed-$i');
        expect(c.length, 4);
        expect(c.contains(RegExp('[IO]')), isFalse);
      }
    });

    test('safeFileName', () {
      expect(safeFileName('Raju K / Sons'), 'Raju-K-Sons');
      expect(safeFileName('ശ്രീകുമാർ'), 'report');
      expect(safeFileName('  '), 'report');
    });
  });

  group('BusinessDetails', () {
    test('empty → no letterhead, default name', () {
      expect(BusinessDetails.empty.hasAny, isFalse);
      expect(BusinessDetails.empty.displayName, 'SitePay');
      expect(BusinessDetails.empty.encode(), '');
    });

    test('round trip + trimming + caps', () {
      final b = BusinessDetails.fromJson({'name': '  Kumar Builders ', 'phone': '123', 'address': 'x' * 300, 'registration': 'GSTIN 32AAAA'});
      expect(b.name, 'Kumar Builders');
      expect(b.address.length, 200);
      expect(BusinessDetails.decode(b.encode()), b);
    });

    test('garbage decodes to empty', () {
      expect(BusinessDetails.decode('{not json'), BusinessDetails.empty);
      expect(BusinessDetails.decode('[1,2]'), BusinessDetails.empty);
      expect(BusinessDetails.decode(null), BusinessDetails.empty);
    });
  });
}
