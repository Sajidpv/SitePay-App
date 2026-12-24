import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/number_format.dart';
import '../../../../domain/history.dart';
import '../../../pay/pay_documents.dart';
import '../../../../data/models/business_details.dart';
import '../doc_model.dart';
import '../doc_number.dart';
import 'common.dart';

List<DocColumn> _cols(bool withDate, bool withType) => [
  if (withDate) DocColumn(t('Date'), flex: 1.35),
  if (withType) DocColumn(t('Type'), flex: 1.1),
  DocColumn(t('Name'), flex: 2.4),
  DocColumn(t('Details'), flex: 2.6),
  DocColumn(t('Amount'), flex: 1.4, align: DocAlign.right),
];

List<DocCell> _row(HistRow x, {required bool withDate, required bool withType}) {
  final detail = x.kind == HistKind.wage ? histDetail(x) : x.note;
  final bal = x.kind == HistKind.wage ? histBalanceText(x) : null;
  return [
    if (withDate) DocCell(fmtDate(x.date)),
    if (withType) DocCell(histKindLabel(x.kind), tone: DocTone.muted),
    DocCell(x.name),
    DocCell(detail, sub: bal != null && bal != '—' ? bal : null, tone: DocTone.muted),
    DocCell(histSign(x), bold: true, tone: x.kind == HistKind.recv ? DocTone.ok : DocTone.normal),
  ];
}

/// Payment history report, By type or By date.
DocModel buildHistoryDoc(PaymentHistoryReportData d, BusinessDetails business, {String? today}) {
  final td = d.generatedOn;
  final blocks = <DocBlock>[
    DocParties([DocField(t('Period'), d.periodText), DocField(t('Filters'), d.filterText)], columns: 2),
    DocStats([
      DocField(t('Wages paid'), inr(d.wages)),
      DocField(t('Suppliers paid'), inr(d.sups)),
      DocField(t('Received'), inr(d.recv), tone: DocTone.ok),
      DocField(t('Net'), d.netText, tone: d.net < 0 ? DocTone.danger : DocTone.normal),
    ]),
    if (d.rows.isEmpty) DocParagraph(t('No payments in this period.'), tone: DocTone.muted),
  ];
  if (d.by == 'date') {
    for (final g in d.byDate) {
      blocks.add(DocHeading(fmtDate(g.date, weekday: true)));
      blocks.add(DocTable(columns: _cols(false, true), rows: [for (final x in g.rows) _row(x, withDate: false, withType: true)]));
    }
  } else {
    for (final k in d.kinds) {
      final rows = d.rowsOf(k);
      blocks.add(DocHeading('${switch (k) { HistKind.wage => t('Wages paid'), HistKind.sup => t('Suppliers paid'), HistKind.recv => t('Received') }} · ${rows.length}'));
      blocks.add(
        DocTable(
          columns: _cols(true, false),
          rows: [for (final x in rows) _row(x, withDate: true, withType: false)],
          footer: [DocCell(t('Total'), bold: true), const DocCell(''), const DocCell(''), DocCell(inr(d.totalOf(k)), bold: true)],
        ),
      );
    }
  }
  blocks.add(DocTotals([
    DocField(t('Wages paid'), inr(d.wages)),
    DocField(t('Suppliers paid'), inr(d.sups)),
    DocField(t('Received'), inr(d.recv)),
    DocField(t('Net (received − paid)'), d.netText, bold: true),
  ]));
  blocks.add(DocSignatures([t('Prepared by'), t('Checked by')]));
  return makeDoc(
    kind: 'history',
    title: t('Payment history report'),
    number: docNumber('HST', td, '${d.periodText}|${d.filterText}|${d.by}|${d.rows.length}'),
    date: td,
    business: business,
    blocks: blocks,
    fileStem: 'payment-history',
    subtitle: [d.by == 'date' ? t('By date') : t('By type')],
    today: td,
  );
}
