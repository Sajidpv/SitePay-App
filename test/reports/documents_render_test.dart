import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/l10n/l10n_registry.dart';
import 'package:sitepay/features/reports/documents/doc_model.dart';
import 'package:sitepay/features/reports/documents/doc_renderer.dart';
import 'package:sitepay/features/reports/documents/pdf_assembler.dart';

import 'doc_samples.dart';

/// Where the visual-check PDFs / PNGs are saved (looked at by a human).
const outDir = '/home/claude/tmp/fl_docs';

void main() {
  setUpAll(registerFeatureL10n);

  for (final lang in [AppLang.en, AppLang.ml]) {
    group('documents render in ${lang.name}', () {
      late Map<String, DocModel> docs;

      setUp(() async {
        final repo = await sampleRepo(ml: lang == AppLang.ml);
        L10n.lang = lang;
        docs = allDocuments(repo);
      });
      tearDown(() => L10n.lang = AppLang.en);

      testWidgets('all ${lang.name} documents → valid A4 PDFs', (tester) async {
        Directory(outDir).createSync(recursive: true);
        await tester.runAsync(() async {
          for (final e in docs.entries) {
            final sw = Stopwatch()..start();
            final r = await const DocRenderer().renderPdf(e.value);
            final ms = sw.elapsedMilliseconds;
            final head = String.fromCharCodes(r.pdf.sublist(0, 5));
            expect(head, '%PDF-', reason: e.key);
            expect(pdfPageCount(r.pdf), r.pageCount, reason: '${e.key} page count');
            expect(r.pageCount, greaterThanOrEqualTo(1));
            // A4 = 595.28 × 841.89 pt
            final s = String.fromCharCodes(r.pdf);
            final box = RegExp(r'/MediaBox\s*\[\s*0\s+0\s+([0-9.]+)\s+([0-9.]+)\s*\]').firstMatch(s);
            expect(box, isNotNull, reason: '${e.key} MediaBox');
            expect(double.parse(box!.group(1)!), closeTo(595.28, .1));
            expect(double.parse(box.group(2)!), closeTo(841.89, .1));
            // compact receipts are one page
            if (e.key.startsWith('receipt-')) expect(r.pageCount, 1, reason: '${e.key} is a one-page receipt');
            expect(r.pdf.length, lessThan(480 * 1024 * r.pageCount), reason: '${e.key} ${r.pdf.length} bytes');
            File('$outDir/${e.key}-${lang.name}.pdf').writeAsBytesSync(r.pdf);
            // ignore: avoid_print
            print('${lang.name} ${e.key.padRight(20)} pages=${r.pageCount} bytes=${r.pdf.length} ${ms}ms');
          }
        });
      }, timeout: const Timeout(Duration(minutes: 6)));

    });
  }
}

