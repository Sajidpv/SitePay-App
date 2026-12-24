import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/utils/amount_words.dart';
import 'package:sitepay/core/utils/number_format.dart';
import 'package:sitepay/features/reports/documents/doc_model.dart';

import 'doc_samples.dart';

String flat(DocModel m) {
  final b = StringBuffer('${m.title}|${m.number}|${m.business.displayName}|');
  for (final x in m.blocks) {
    switch (x) {
      case DocHeading():
        b.write('${x.text}|');
      case DocParagraph():
        b.write('${x.text}|');
      case DocParties():
        for (final f in x.fields) {
          b.write('${f.label}:${f.value}|');
        }
      case DocStats():
        for (final f in x.stats) {
          b.write('${f.label}:${f.value}|');
        }
      case DocTable():
        for (final c in x.columns) {
          b.write('${c.label}|');
        }
        for (final r in x.rows) {
          for (final c in r) {
            b.write('${c.text}|');
          }
        }
        for (final c in x.footer ?? const <DocCell>[]) {
          b.write('${c.text}|');
        }
      case DocTotals():
        for (final f in x.lines) {
          b.write('${f.label}:${f.value}|');
        }
      case DocAmountWords():
        b.write('${x.label}:${x.words}|');
      case DocNotes():
        b.write('${x.title}|${x.lines.join('|')}|');
      case DocSignatures():
        b.write('${x.labels.join('|')}|${x.names.join('|')}|');
      case DocSpacer():
        break;
    }
  }
  return b.toString();
}

void main() {
  for (final lang in [AppLang.en, AppLang.ml]) {
    group('document content [${lang.name}]', () {
      late Map<String, DocModel> docs;
      setUp(() async {
        final repo = await sampleRepo(ml: lang == AppLang.ml);
        L10n.lang = lang;
        docs = allDocuments(repo);
      });
      tearDown(() => L10n.lang = AppLang.en);

      test('every document has the formal furniture', () {
        for (final e in docs.entries) {
          final m = e.value;
          expect(m.number, matches(RegExp(r'^[A-Z]{3}-\d{8}-[A-Z0-9]{4}$|^EST-')), reason: '${e.key} number ${m.number}');
          expect(m.business.displayName, 'Kumar Builders & Contractors');
          expect(m.labels.computerGenerated, isNotEmpty);
          expect(flat(m), isNot(contains('null')), reason: '${e.key} contains "null"');
          expect(flat(m), isNot(contains('NaN')), reason: e.key);
          expect(flat(m), isNot(contains('Infinity')), reason: e.key);
        }
      });

      test('quotation: grand total and words agree', () {
        final f = flat(docs['quotation']!);
        expect(f, contains(inr(226000)));
        expect(f, contains(amountInWords(226000)));
        expect(f, contains('EST-0007'));
      });

      test('wage receipt shows amount + words; compact', () {
        final m = docs['receipt-wage']!;
        expect(m.compact, isTrue);
        final f = flat(m);
        expect(f, contains(inr(1000)));
        expect(f, contains(amountInWords(1000)));
        expect(m.number, startsWith('WPR-'));
      });

      test('supplier voucher + client receipt prefixes and amounts', () {
        expect(docs['receipt-supplier']!.number, startsWith('SPV-'));
        expect(flat(docs['receipt-supplier']!), contains(inr(5000)));
        expect(docs['receipt-client']!.number, startsWith('RCP-'));
        expect(flat(docs['receipt-client']!), contains(inr(4000)));
        expect(flat(docs['receipt-client']!), contains(amountInWords(4000)));
      });

      test('site report ties to profit figures (received 25,000 − cost 13,675 = 11,325)', () {
        final f = flat(docs['site-report']!);
        expect(f, contains(inr(25000)));
        expect(f, contains(inr(13675)));
        expect(f, contains(inr(11325)));
      });

      test('employee statement: earned 1,600, paid 1,000, balance 600', () {
        final f = flat(docs['employee-report']!);
        expect(f, contains(inr(1600)));
        expect(f, contains(inr(1000)));
        expect(f, contains(inr(600)));
        if (lang == AppLang.ml) expect(f, contains('ശ്രീകുമാർ കൃഷ്ണൻകുട്ടി നായർ'));
      });

      test('supplier statement: bought 21,000, paid 5,000, due 16,000 and words', () {
        final f = flat(docs['supplier-statement']!);
        expect(f, contains(inr(21000)));
        expect(f, contains(inr(5000)));
        expect(f, contains(inr(16000)));
        expect(f, contains(amountInWords(16000)));
        if (lang == AppLang.ml) expect(f, contains('ശർമ്മ ട്രേഡേഴ്സ്'));
      });

      test('overview report: money received 59,000, spent 32,875, profit 26,125', () {
        final f = flat(docs['report-overview']!);
        for (final v in [59000, 32875, 26125]) {
          expect(f, contains(inr(v)));
        }
      });

      test('numbers are deterministic: same record → same number on every build', () async {
        final repo = await sampleRepo(ml: lang == AppLang.ml);
        final first = allDocuments(repo);
        final again = allDocuments(repo);
        for (final e in first.entries) {
          expect(again[e.key]!.number, e.value.number, reason: e.key);
        }
      });
    });
  }
}
