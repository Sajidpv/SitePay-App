import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/data/models/business_details.dart';
import 'package:sitepay/features/reports/documents/doc_model.dart';
import 'package:sitepay/features/reports/documents/doc_renderer.dart';
import 'package:sitepay/features/reports/documents/pdf_assembler.dart';

const _ml = 'ശ്രീകുമാർ കൃഷ്ണൻകുട്ടി നായർ (കൊച്ചി വില്ല – ഗ്രീൻ ഹോംസ് ഫേസ് രണ്ട്) ഇലക്ട്രിക്കൽ വർക്ക്';

DocModel doc(int rows, {bool ml = false, bool mixed = false}) => DocModel(
  kind: 'test',
  title: 'REPORT',
  number: 'RPT-1',
  date: '2026-12-20',
  generatedOn: '2026-12-20',
  business: const BusinessDetails(name: 'Kumar Builders', phone: '+91 98765 43210'),
  fileStem: 'x',
  blocks: [
    const DocParties([DocField('Site', 'Green Villa'), DocField('Client', 'ശ്രീകുമാർ')]),
    const DocHeading('Items'),
    DocTable(
      columns: const [DocColumn('#', flex: .5), DocColumn('Item', flex: 4), DocColumn('Amount', flex: 1.5, align: DocAlign.right)],
      rows: [
        for (var i = 0; i < rows; i++) [DocCell('${i + 1}'), DocCell(ml || (mixed && i % 3 == 0) ? _ml : 'Item number $i'), DocCell('₹${i * 1000}')],
      ],
      footer: const [DocCell(''), DocCell('Total', bold: true), DocCell('₹9,99,999', bold: true)],
    ),
    const DocAmountWords('In words', 'Rupees Nine Lakh Only'),
    const DocSignatures(['Prepared by', 'Received by']),
  ],
);

void main() {
  const r = DocRenderer();

  group('layout (measured, real fonts)', () {
    testWidgets('1 row → 1 page, 30 rows → 1–2 pages, 300 rows → many; no page overflows', (t) async {
      await t.runAsync(() async {
        final one = r.layout(doc(1));
        final thirty = r.layout(doc(30));
        final many = r.layout(doc(300));
        expect(one.pageCount, 1);
        expect(thirty.pageCount, inInclusiveRange(1, 2));
        expect(many.pageCount, greaterThan(5));
        for (final l in [one, thirty, many]) {
          for (var p = 0; p < l.pages.length; p++) {
            final cap = p == 0 ? l.spec.firstCapacity : l.spec.nextCapacity;
            final used = l.pages[p].items.fold<double>(0, (s, i) => s + l.measured[i.atom].height);
            expect(used, lessThanOrEqualTo(cap + .01), reason: 'page ${p + 1}');
          }
        }
      });
    });

    testWidgets('table header repeats on each continuation page, rows are never split', (t) async {
      await t.runAsync(() async {
        final l = r.layout(doc(120));
        final seen = <int>[];
        for (var p = 1; p < l.pages.length; p++) {
          final first = l.pages[p].items.first;
          expect(first.repeatedHeader || l.measured[first.atom].isTableHeader, isTrue, reason: 'page ${p + 1} starts with the table header');
        }
        for (final pg in l.pages) {
          for (final it in pg.items) {
            if (!it.repeatedHeader) seen.add(it.atom);
          }
        }
        expect(seen.toSet().length, seen.length, reason: 'every atom placed exactly once');
        expect(seen.length, l.measured.length);
      });
    });

    testWidgets('Malayalam long names wrap: rows get taller than English, nothing is lost', (t) async {
      await t.runAsync(() async {
        final en = r.layout(doc(20));
        final ml = r.layout(doc(20, ml: true));
        double rowH(DocLayout l) => l.measured.where((a) => a.tableId != null && !a.isTableHeader).map((a) => a.height).reduce((a, b) => a > b ? a : b);
        expect(rowH(ml), greaterThan(rowH(en) * 1.5), reason: 'wrapped to ≥2 lines');
        expect(ml.pageCount, greaterThanOrEqualTo(en.pageCount));
      });
    });
  });

  group('PDF assembly', () {
    testWidgets('A4 pages, count matches, valid header, tagged metadata', (t) async {
      await t.runAsync(() async {
        final res = await r.renderPdf(doc(100, mixed: true));
        final s = String.fromCharCodes(res.pdf);
        expect(s.startsWith('%PDF-'), isTrue);
        expect(pdfPageCount(res.pdf), res.pageCount);
        expect(res.pageCount, greaterThan(1));
        final boxes = RegExp(r'/MediaBox\s*\[\s*0\s+0\s+([0-9.]+)\s+([0-9.]+)').allMatches(s).toList();
        expect(boxes.length, res.pageCount);
        for (final b in boxes) {
          expect(double.parse(b.group(1)!), closeTo(595.28, .1));
          expect(double.parse(b.group(2)!), closeTo(841.89, .1));
        }
        expect(s, contains('SitePay'));
      });
    });

    testWidgets('a dense 3-page report stays under 1.5 MB and renders quickly', (t) async {
      await t.runAsync(() async {
        final sw = Stopwatch()..start();
        final res = await r.renderPdf(doc(70, mixed: true));
        final ms = sw.elapsedMilliseconds;
        // ignore: avoid_print
        print('dense: pages=${res.pageCount} bytes=${res.pdf.length} ${ms}ms');
        expect(res.pageCount, 3);
        expect(res.pdf.length, lessThan(1500 * 1024));
        expect(ms, lessThan(15000));
        Directory('/home/claude/tmp/fl_docs').createSync(recursive: true);
        File('/home/claude/tmp/fl_docs/dense.pdf').writeAsBytesSync(res.pdf);
      });
    });

    test('empty list of pages still yields a valid (blank) PDF', () async {
      final pdf = await assemblePdf(const []);
      expect(String.fromCharCodes(pdf.sublist(0, 5)), '%PDF-');
    });

    testWidgets('progress callback reports 0..N pages in order', (t) async {
      await t.runAsync(() async {
        final calls = <List<int>>[];
        final res = await r.renderPdf(doc(100), onProgress: (d, n) => calls.add([d, n]));
        expect(calls.first, [0, res.pageCount]);
        expect(calls.last, [res.pageCount, res.pageCount]);
        expect(calls.length, res.pageCount + 1);
      });
    });
  });
}
