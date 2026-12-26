import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/number_format.dart';
import '../../../../data/models/money.dart';
import '../../../../data/models/site.dart';
import '../../../../domain/filters.dart';
import '../../../sites/viewmodel/site_report_document.dart';
import '../../../../data/models/business_details.dart';
import '../doc_model.dart';
import '../doc_number.dart';
import 'common.dart';


/// Site profit / loss report.
DocModel buildSiteReportDoc(SiteReportDocument d, BusinessDetails business, {String? today}) {
  final td = today0(today);
  final status = SiteStatus.labelEn[d.status] ?? 'Active';
  final blocks = <DocBlock>[
    DocParties([
      DocField(t('Site'), d.siteName),
      DocField(t('Client'), d.clientName),
      DocField(t('Site type'), '${d.siteKind} · ${t(status)}'),
      DocField(t('Period'), d.periodText.split(' · ').last),
      if (d.filterText.isNotEmpty) DocField(t('Filters'), d.filterText),
      if (d.contract != null) DocField(t('Contract value (all time)'), inr(d.contract!)),
    ], columns: 3),
    DocStats([
      DocField(t('Received'), inr(d.received), tone: DocTone.ok),
      DocField(t('Total cost'), inr(d.cost)),
      DocField(d.profit >= 0 ? t('Profit') : t('Loss'), inr(d.profit.abs()), tone: d.profit >= 0 ? DocTone.ok : DocTone.danger),
      DocField(t('Pending to recover'), inr(d.pending), tone: d.pending > 0 ? DocTone.warn : DocTone.normal),
    ]),
    DocHeading(t('Cost summary')),
    DocTable(
      columns: [DocColumn(t('Item'), flex: 4), DocColumn(t('Amount'), flex: 1.6, align: DocAlign.right)],
      rows: [
        [DocCell(t('Wages')), DocCell(inr(d.wages))],
        [DocCell(t('Allowances')), DocCell(inr(d.allowances))],
        [DocCell(t('OT')), DocCell(inr(d.ot))],
        if (d.bonus > 0) [DocCell(t('Bonus')), DocCell(inr(d.bonus))],
        [DocCell(t('Labour cost'), bold: true), DocCell(inr(d.labour), bold: true)],
        for (final k in ExpCat.keys) [DocCell('${t('Expenses')} · ${catLabel(k)}'), DocCell(inr(d.byCategory[k] ?? 0))],
        [DocCell(t('Expenses'), bold: true), DocCell(inr(d.expenses), bold: true)],
      ],
      footer: [DocCell(t('Total cost'), bold: true), DocCell(inr(d.cost), bold: true)],
    ),
    DocTotals([
      DocField(t('Received'), inr(d.received)),
      DocField(t('Total cost'), inr(d.cost)),
      DocField(d.profit >= 0 ? t('Profit') : t('Loss'), inr(d.profit.abs()), bold: true, tone: d.profit >= 0 ? DocTone.ok : DocTone.danger),
      DocField(t('Pending to recover'), inr(d.pending) + (d.over > 0 ? ' (${t('Extra received {amt}', {'amt': inr(d.over)})})' : '')),
      DocField(t('Profit if everything is collected'), inr(d.profitIfCollected)),
      if (d.contract != null) DocField(t('Balance to receive on contract (all time)'), inr(d.balance ?? 0)),
    ]),
    if (d.receipts.isNotEmpty) ...[
      DocHeading(t('Payments received')),
      DocTable(
        columns: [DocColumn(t('Date'), flex: 1.4), DocColumn(t('Type'), flex: 1.2), DocColumn(t('Note'), flex: 3), DocColumn(t('Amount'), flex: 1.5, align: DocAlign.right)],
        rows: [
          for (final x in d.receipts) [DocCell(fmtDate(x.date)), DocCell(x.extra ? t('Extra work') : t('Contract'), tone: DocTone.muted), DocCell(x.note), DocCell(inr(x.amount), bold: true)],
        ],
        footer: [DocCell(t('Total'), bold: true), const DocCell(''), const DocCell(''), DocCell(inr(d.receipts.fold<double>(0, (s, x) => s + x.amount)), bold: true)],
      ),
    ],
    if (d.expenseRows.isNotEmpty) ...[
      DocHeading(t('Expenses')),
      DocTable(
        columns: [DocColumn(t('Date'), flex: 1.3), DocColumn(t('Category'), flex: 1.2), DocColumn(t('Supplier / note'), flex: 3), DocColumn(t('Amount'), flex: 1.5, align: DocAlign.right)],
        rows: [
          for (final x in d.expenseRows)
            [
              DocCell(fmtDate(x.date)),
              DocCell(catLabel(x.category), tone: DocTone.muted),
              DocCell(joinNonEmpty([x.supplier, x.credit ? t('credit') : null, x.billable ? t('recover') : null]), sub: x.note.isNotEmpty ? x.note : null),
              DocCell(inr(x.amount), bold: true),
            ],
        ],
        footer: [DocCell(t('Total'), bold: true), const DocCell(''), const DocCell(''), DocCell(inr(d.expenseRows.fold<double>(0, (s, x) => s + x.amount)), bold: true)],
      ),
    ],
    if (d.workers.isNotEmpty) ...[
      DocHeading(t('Labour')),
      DocTable(
        columns: [DocColumn(t('Employee'), flex: 3.4), DocColumn(t('Days'), flex: 1, align: DocAlign.right), DocColumn(t('Total'), flex: 1.6, align: DocAlign.right)],
        rows: [
          for (final x in d.workers) [DocCell(x.label), DocCell('${x.days}'), DocCell(inr(x.total), bold: true)],
        ],
        footer: [DocCell(t('Total'), bold: true), DocCell('${d.workersDays}', bold: true), DocCell(inr(d.workersTotal), bold: true)],
      ),
    ],
    if (d.shops.isNotEmpty) ...[
      DocHeading(t('Suppliers')),
      DocTable(
        columns: [DocColumn(t('Supplier'), flex: 3.4), DocColumn(t('Bills'), flex: 1, align: DocAlign.right), DocColumn(t('Total'), flex: 1.6, align: DocAlign.right)],
        rows: [
          for (final x in d.shops) [DocCell(x.label), DocCell('${x.bills}'), DocCell(inr(x.total), bold: true)],
        ],
        footer: [DocCell(t('Total'), bold: true), const DocCell(''), DocCell(inr(d.shopsTotal), bold: true)],
      ),
    ],
    DocParagraph(t('Cost = labour + recorded expenses.'), tone: DocTone.muted),
    DocSignatures([t('Prepared by'), t('Checked by')]),
  ];
  return makeDoc(
    kind: 'site-report',
    title: t('Site profit / loss report'),
    number: docNumber('SRP', td, '${d.siteId}|${d.periodText}|${d.filterText}'),
    date: td,
    business: business,
    blocks: blocks,
    fileStem: 'site-${safeFileName(d.siteName)}',
    subtitle: [d.siteName],
    today: td,
  );
}

