import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/amount_words.dart';
import '../../../../core/utils/number_format.dart';
import '../../../../domain/filters.dart';
import '../../../../domain/suppliers.dart';
import '../../../pay/pay_documents.dart';
import '../../../../data/models/business_details.dart';
import '../doc_model.dart';
import '../doc_number.dart';
import 'common.dart';

/// Supplier statement (ledger).
DocModel buildSupplierStatementDoc(SupplierStatementData d, BusinessDetails business, {String? today}) {
  final td = d.generatedOn;
  final s = d.sup;
  final buys = d.detail.buys;
  final pays = d.detail.pays;
  final blocks = <DocBlock>[
    DocParties([
      DocField(t('Supplier'), s.name),
      DocField(t('Period'), d.periodText),
      if (d.filterText.isNotEmpty) DocField(t('Filters'), d.filterText),
    ], columns: 3),
    DocStats([
      DocField(t('Bought on credit'), inr(s.credit)),
      DocField(t('Paid so far'), inr(s.paid), tone: DocTone.ok),
      s.advance > 0 ? DocField(t('Advance paid'), inr(s.advance)) : DocField(t('Still to pay'), inr(s.still), tone: s.still > 0 ? DocTone.warn : DocTone.normal),
    ], columns: 3),
    DocParagraph(t('Credit, paid and still to pay are all time. The lists below follow the period and site filters.'), tone: DocTone.muted),
    DocHeading(t('Purchases')),
    DocTable(
      emptyText: t('No purchases in this period.'),
      columns: [DocColumn(t('Date'), flex: 1.4), DocColumn(t('Site · Category'), flex: 3.2), DocColumn(t('Paid by'), flex: 1.1), DocColumn(t('Amount'), flex: 1.5, align: DocAlign.right)],
      rows: [
        for (final x in buys)
          [DocCell(fmtDate(x.date)), DocCell('${d.siteOf(x.siteId)} · ${catLabel(x.category)}', sub: x.note.isNotEmpty ? x.note : null), DocCell(expPay(x) == 'credit' ? t('Credit') : t('Cash'), tone: DocTone.muted), DocCell(inr(x.amount), bold: true)],
      ],
      footer: buys.isEmpty ? null : [DocCell(t('Total'), bold: true), const DocCell(''), const DocCell(''), DocCell(inr(d.detail.buysTotal), bold: true)],
    ),
    DocHeading(t('Payments made')),
    DocTable(
      emptyText: t('No payments in this period.'),
      columns: [DocColumn(t('Date'), flex: 1.4), DocColumn(t('Note'), flex: 4.3), DocColumn(t('Amount'), flex: 1.5, align: DocAlign.right)],
      rows: [
        for (final x in pays) [DocCell(fmtDate(x.date)), DocCell(x.note), DocCell(inr(x.amount), bold: true)],
      ],
      footer: pays.isEmpty ? null : [DocCell(t('Total'), bold: true), const DocCell(''), DocCell(inr(d.detail.paysTotal), bold: true)],
    ),
    DocTotals([
      DocField(t('Bought on credit'), inr(s.credit)),
      DocField(t('Paid so far'), inr(s.paid)),
      DocField(s.advance > 0 ? t('Advance paid') : t('Still to pay'), inr(s.advance > 0 ? s.advance : s.still), bold: true, tone: s.still > 0 ? DocTone.warn : DocTone.normal),
    ]),
    if (s.still > 0) DocAmountWords(t('Amount in words'), amountInWords(s.still)),
    DocParagraph(t('Still to pay is all time.'), tone: DocTone.muted),
    DocSignatures([t('Prepared by'), t('Supplier acknowledgement')], names: ['', s.name]),
  ];
  return makeDoc(
    kind: 'statement',
    title: t('Supplier statement'),
    number: docNumber('STM', td, '${s.key}|${d.periodText}|${d.filterText}'),
    date: td,
    business: business,
    blocks: blocks,
    fileStem: 'supplier-${safeFileName(s.name)}',
    subtitle: [s.name],
    today: td,
  );
}
