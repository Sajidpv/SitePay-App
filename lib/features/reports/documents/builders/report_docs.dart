import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/number_format.dart';
import '../../../../data/models/business_details.dart';
import '../../../../data/models/site.dart';
import '../../../../domain/figures.dart';
import '../../../../domain/suppliers.dart';
import '../../viewmodel/report_models.dart';
import '../../viewmodel/report_texts.dart' show shortDate;
import '../doc_model.dart';
import '../doc_number.dart';
import 'common.dart';

DocTone _balTone(double b) => b <= 0 ? DocTone.ok : DocTone.danger;
String _bal(double b) => b == 0
    ? t('Paid')
    : b < 0
    ? t('Extra {amt}', {'amt': inr(-b)})
    : inr(b);

/// The six Reports-tab reports as formal documents.
DocModel buildReportDoc(ReportData d, BusinessDetails business, {String? today}) {
  final td = today0(today);
  final (kind, blocks, stem) = switch (d) {
    OverviewReport() => ('report-overview', _overview(d), 'overview'),
    LabourReport() => ('report-labour', _labour(d), 'wages-by-${d.group}'),
    MaterialsReport() => ('report-materials', _materials(d), 'expenses-by-${d.group}'),
    SuppliersReport() => ('report-suppliers', _suppliers(d), 'suppliers'),
    ProfitLossReport() => ('report-sites', _profitLoss(d), 'sites-pl'),
    WeeklyReport() => ('report-weekly', _weekly(d), 'weekly'),
  };
  return makeDoc(
    kind: kind,
    title: d.title,
    number: docNumber('RPT', td, '$kind|${d.period}|${d.filterText}'),
    date: td,
    business: business,
    fileStem: stem,
    today: td,
    blocks: [
      DocParties([DocField(t('Period'), d.period), if (d.filterText.isNotEmpty) DocField(t('Filters'), d.filterText)], columns: 2),
      ...blocks,
      DocSignatures([t('Prepared by'), t('Checked by')]),
    ],
  );
}

List<DocBlock> _overview(OverviewReport d) {
  final o = d.figures;
  final slices = costSlices(o.labour, o.byCat).where((s) => s.value > 0).toList();
  return [
    DocStats([
      DocField(t('Sites'), d.sitesText),
      DocField(t('Money received'), inr(o.received), tone: DocTone.ok),
      DocField(t('Money spent'), inr(o.spent)),
      DocField(o.profit >= 0 ? t('Profit') : t('Loss'), inr(o.profit.abs()), tone: o.profit >= 0 ? DocTone.ok : DocTone.danger),
      DocField(t('Labour'), inr(o.labour)),
      DocField(t('Materials'), inr(o.materials)),
      DocField(t('Other costs'), inr(o.other)),
      DocField(t('Still to receive'), inr(o.stillRecv)),
      DocField(t('To collect from client'), inr(o.collect), tone: o.collect > 0 ? DocTone.warn : DocTone.normal),
      DocField(t('Wages to pay'), inr(o.wages), tone: o.wages > 0 ? DocTone.warn : DocTone.normal),
      DocField(t('Owe to shops'), inr(o.owe), tone: o.owe > 0 ? DocTone.warn : DocTone.normal),
    ]),
    DocHeading(t('Where the money went')),
    DocTable(
      emptyText: t('No money spent in this period.'),
      columns: [DocColumn(t('Item'), flex: 3.4), DocColumn(t('Share'), flex: 1, align: DocAlign.right), DocColumn(t('Amount'), flex: 1.6, align: DocAlign.right)],
      rows: [
        for (final s in slices) [DocCell(s.label), DocCell('${pctOf(s.value, o.spent)}%', tone: DocTone.muted), DocCell(inr(s.value), bold: true)],
      ],
      footer: slices.isEmpty ? null : [DocCell(t('Total'), bold: true), const DocCell(''), DocCell(inr(o.spent), bold: true)],
    ),
    DocHeading(t('All sites at a glance')),
    DocTable(
      emptyText: t('No sites match.'),
      columns: [
        DocColumn(t('Site'), flex: 2.8),
        DocColumn(t('Status'), flex: 1.2),
        DocColumn(t('Received'), flex: 1.5, align: DocAlign.right),
        DocColumn(t('Spent'), flex: 1.5, align: DocAlign.right),
        DocColumn(t('Profit / Loss'), flex: 1.6, align: DocAlign.right),
      ],
      rows: [
        for (final x in d.rows)
          [
            DocCell(x.site.name, sub: x.site.isContract && (x.contract ?? 0) > 0 ? t('{p}% of contract received', {'p': pctOf(x.allContract, x.contract!)}) : null),
            DocCell(t(SiteStatus.labelEn[x.site.effectiveStatus]!), tone: DocTone.muted),
            DocCell(inr(x.received)),
            DocCell(inr(x.cost)),
            DocCell(inr(x.profit), bold: true, tone: x.profit >= 0 ? DocTone.ok : DocTone.danger),
          ],
        if (d.hasUnassigned) [DocCell(t('Not assigned to a site')), const DocCell(''), const DocCell('–'), DocCell(inr(o.unStaff + o.unExp)), const DocCell('')],
      ],
    ),
    DocParagraph(t('Money spent = labour (wages, allowances, overtime) + materials and other costs. Still to receive, To collect and Owe to shops are all-time figures.'), tone: DocTone.muted),
  ];
}

List<DocBlock> _labour(LabourReport d) {
  final w = d.data;
  final g = labourGroupLabel(d.group);
  return [
    DocStats([
      DocField(t('Total'), inr(w.tot.total)),
      DocField(t('Paid'), inr(w.tot.paid), tone: DocTone.ok),
      DocField(t('Balance'), _bal(w.tot.balance), tone: _balTone(w.tot.balance)),
      DocField(t('Employees fully paid'), t('{n} of {m}', {'n': w.nFull, 'm': w.nEmps})),
    ]),
    DocHeading(t('Wages by {g}', {'g': g.toLowerCase()})),
    DocTable(
      emptyText: t('Nothing matches these filters'),
      columns: [
        DocColumn(g, flex: 2.6),
        DocColumn(t('Days'), flex: .8, align: DocAlign.right),
        DocColumn(t('Wages'), flex: 1.35, align: DocAlign.right),
        DocColumn(t('Allow.'), flex: 1.2, align: DocAlign.right),
        DocColumn(t('OT'), flex: 1.1, align: DocAlign.right),
        if (w.tot.bonus > 0) DocColumn(t('Bonus'), flex: 1.2, align: DocAlign.right),
        DocColumn(t('Total'), flex: 1.4, align: DocAlign.right),
        DocColumn(t('Paid'), flex: 1.4, align: DocAlign.right),
        DocColumn(t('Balance'), flex: 1.4, align: DocAlign.right),
      ],
      rows: [
        for (final x in w.rows)
          [DocCell(x.label), DocCell('${x.days}'), DocCell(inr(x.wages)), DocCell(inr(x.allow)), DocCell(inr(x.ot)), if (w.tot.bonus > 0) DocCell(inr(x.bonus)), DocCell(inr(x.total)), DocCell(inr(x.paid)), DocCell(_bal(x.balance), bold: true, tone: _balTone(x.balance))],
      ],
      footer: [
        DocCell(t('Total'), bold: true),
        DocCell('${w.tot.days}', bold: true),
        DocCell(inr(w.tot.wages), bold: true),
        DocCell(inr(w.tot.allow), bold: true),
        DocCell(inr(w.tot.ot), bold: true),
        if (w.tot.bonus > 0) DocCell(inr(w.tot.bonus), bold: true),
        DocCell(inr(w.tot.total), bold: true),
        DocCell(inr(w.tot.paid), bold: true),
        DocCell(_bal(w.tot.balance), bold: true),
      ],
    ),
  ];
}

List<DocBlock> _materials(MaterialsReport d) {
  final e = d.data;
  final g = materialsGroupLabel(d.group);
  return [
    DocStats([
      DocField(t('Total expenses'), inr(e.tot.total)),
      DocField(t('Our cost'), inr(e.tot.our)),
      DocField(t('Bought on credit'), inr(e.tot.credit)),
      DocField(t('To recover (all time)'), inr(e.outTotal), tone: e.outTotal > 0 ? DocTone.warn : DocTone.normal),
      DocField(t('Recovered'), inr(e.recovered), tone: DocTone.ok),
    ], columns: 5),
    DocHeading(t('Expenses by {g}', {'g': g.toLowerCase()})),
    DocTable(
      emptyText: t('No expenses yet.'),
      columns: [
        DocColumn(g, flex: 2.8),
        DocColumn(t('Count'), flex: .9, align: DocAlign.right),
        DocColumn(t('Total'), flex: 1.5, align: DocAlign.right),
        DocColumn(t('Our cost'), flex: 1.5, align: DocAlign.right),
        DocColumn(t('Recover'), flex: 1.4, align: DocAlign.right),
        DocColumn(t('Credit'), flex: 1.4, align: DocAlign.right),
      ],
      rows: [
        for (final x in e.rows) [DocCell(x.label), DocCell('${x.count}'), DocCell(inr(x.total), bold: true), DocCell(inr(x.our)), DocCell(inr(x.rec)), DocCell(inr(x.credit))],
      ],
      footer: e.rows.isEmpty ? null : [DocCell(t('Total'), bold: true), DocCell('${e.tot.count}', bold: true), DocCell(inr(e.tot.total), bold: true), DocCell(inr(e.tot.our), bold: true), DocCell(inr(e.tot.rec), bold: true), DocCell(inr(e.tot.credit), bold: true)],
    ),
    if (e.out.isNotEmpty) ...[
      DocHeading(t('To recover')),
      DocTable(
        columns: [DocColumn(t('Site'), flex: 4), DocColumn(t('Amount'), flex: 1.6, align: DocAlign.right)],
        rows: [
          for (final x in e.out) [DocCell(x.site.name), DocCell(inr(x.amt), bold: true, tone: DocTone.warn)],
        ],
        footer: [DocCell(t('Total'), bold: true), DocCell(inr(e.outTotal), bold: true)],
      ),
      DocParagraph(t('Outstanding per site, all time (period and category are ignored).'), tone: DocTone.muted),
    ],
  ];
}

List<DocBlock> _suppliers(SuppliersReport d) {
  final s = d.data;
  String status(SupplierRow x) => x.still > 0
      ? inr(x.still)
      : x.advance > 0
      ? t('Advance {amt}', {'amt': inr(x.advance)})
      : t('Settled');
  return [
    DocStats([
      DocField(t('Bought on credit'), inr(s.totalCredit)),
      DocField(t('Paid so far'), inr(s.totalPaid), tone: DocTone.ok),
      DocField(t('Still to pay'), inr(s.total), tone: s.total > 0 ? DocTone.warn : DocTone.normal),
      if (s.advance > 0) DocField(t('Advance paid'), inr(s.advance)),
    ], columns: s.advance > 0 ? 4 : 3),
    DocHeading(t('By shop (most owed first)')),
    DocTable(
      emptyText: t('No suppliers yet.'),
      columns: [DocColumn(t('Supplier'), flex: 3), DocColumn(t('Bought on credit'), flex: 1.6, align: DocAlign.right), DocColumn(t('Paid so far'), flex: 1.5, align: DocAlign.right), DocColumn(t('Still to pay'), flex: 1.6, align: DocAlign.right)],
      rows: [
        for (final x in s.all) [DocCell(x.name), DocCell(inr(x.credit)), DocCell(inr(x.paid)), DocCell(status(x), bold: true, tone: x.still > 0 ? DocTone.warn : DocTone.muted)],
      ],
      footer: s.all.isEmpty ? null : [DocCell(t('Total'), bold: true), DocCell(inr(s.totalCredit), bold: true), DocCell(inr(s.totalPaid), bold: true), DocCell(inr(s.total), bold: true)],
    ),
    DocParagraph(t('Still to pay = bought on credit − paid so far, all time, all sites.'), tone: DocTone.muted),
  ];
}

List<DocBlock> _profitLoss(ProfitLossReport d) => [
  DocStats([
    DocField(t('Received'), inr(d.received), tone: DocTone.ok),
    DocField(t('Labour cost'), inr(d.staff)),
    DocField(t('Expenses'), inr(d.exp)),
    DocField(d.profit >= 0 ? t('Profit') : t('Loss'), inr(d.profit.abs()), tone: d.profit >= 0 ? DocTone.ok : DocTone.danger),
  ]),
  DocHeading(t('All sites – Profit / Loss')),
  DocTable(
    emptyText: t('No sites yet.'),
    columns: [
      DocColumn(t('Site'), flex: 2.6),
      DocColumn(t('Received'), flex: 1.4, align: DocAlign.right),
      DocColumn(t('Labour'), flex: 1.4, align: DocAlign.right),
      DocColumn(t('Expenses'), flex: 1.4, align: DocAlign.right),
      DocColumn(t('To recover'), flex: 1.3, align: DocAlign.right),
      DocColumn(t('Profit / Loss'), flex: 1.5, align: DocAlign.right),
    ],
    rows: [
      for (final x in d.rows)
        [
          DocCell(x.site.name),
          DocCell(inr(x.received)),
          DocCell(inr(x.staff)),
          DocCell(inr(x.exp)),
          DocCell(x.pending > 0 ? inr(x.pending) : '–'),
          DocCell(inr(x.profit), bold: true, tone: x.profit >= 0 ? DocTone.ok : DocTone.danger),
        ],
      if (d.hasUnassigned) [DocCell(t('No site')), const DocCell('–'), DocCell(inr(d.unStaff)), DocCell(inr(d.unExp)), const DocCell('–'), DocCell(inr(-(d.unStaff + d.unExp)), bold: true, tone: DocTone.danger)],
    ],
    footer: [
      DocCell(t('Total'), bold: true),
      DocCell(inr(d.received), bold: true),
      DocCell(inr(d.staff), bold: true),
      DocCell(inr(d.exp), bold: true),
      DocCell(d.recover > 0 ? inr(d.recover) : '–', bold: true),
      DocCell(inr(d.profit), bold: true, tone: d.profit >= 0 ? DocTone.ok : DocTone.danger),
    ],
  ),
  DocParagraph(t('Cost = labour + recorded expenses.'), tone: DocTone.muted),
];

List<DocBlock> _weekly(WeeklyReport d) => [
  DocHeading(t('Weekly summary')),
  DocTable(
    columns: [DocColumn(t('Week'), flex: 2.4), DocColumn(t('Paid to'), flex: 1, align: DocAlign.right), DocColumn(t('Earned'), flex: 1.5, align: DocAlign.right), DocColumn(t('Paid'), flex: 1.5, align: DocAlign.right), DocColumn(t('Balance'), flex: 1.5, align: DocAlign.right)],
    rows: [
      for (final w in d.weeks) [DocCell('${shortDate(w.range.from!)} – ${shortDate(w.range.to!)}'), DocCell('${w.nPaid}/${w.n}'), DocCell(inr(w.earned)), DocCell(inr(w.paid)), DocCell(_bal(w.balance), bold: true, tone: _balTone(w.balance))],
    ],
  ),
  DocParagraph(t('Period filter is ignored here.'), tone: DocTone.muted),
];
