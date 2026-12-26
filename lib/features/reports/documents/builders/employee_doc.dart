import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/number_format.dart';
import '../../../../domain/wages.dart';
import '../../../staff/viewmodel/employee_report.dart';
import '../../../../data/models/business_details.dart';
import '../doc_model.dart';
import '../doc_number.dart';
import 'common.dart';

/// Employee report / wage statement.
DocModel buildEmployeeDoc(EmployeeReportData d, BusinessDetails business, {String? today}) {
  final f = d.figures;
  final e = d.employee;
  final td = today0(today);
  final tiles = reportTiles(d);
  final blocks = <DocBlock>[
    DocParties([
      DocField(t('Employee'), e.name),
      DocField(t('Role'), e.role),
      DocField(t('Phone'), e.phone),
      DocField(t('Period'), d.periodText == d.rangeText ? d.rangeText : '${d.periodText}\n${d.rangeText}'),
    ], columns: 4),
    DocStats([
      for (final x in tiles)
        DocField(x.label, x.text, tone: x.warn ? DocTone.warn : DocTone.normal),
    ]),
    if (f.bySite.isNotEmpty) ...[
      DocHeading(t('By site')),
      DocTable(
        columns: [DocColumn(t('Site'), flex: 3.4), DocColumn(t('Days'), flex: 1, align: DocAlign.right), DocColumn(t('Total'), flex: 1.6, align: DocAlign.right)],
        rows: [
          for (final x in f.bySite) [DocCell(x.label), DocCell('${x.days}'), DocCell(inr(x.total), bold: true)],
        ],
        footer: [DocCell(t('Total'), bold: true), DocCell('${f.bySite.fold<int>(0, (s, x) => s + x.days)}', bold: true), DocCell(inr(f.earned), bold: true)],
      ),
    ],
    DocHeading(t('Days worked')),
    DocTable(
      emptyText: t('No attendance in this period.'),
      columns: [
        DocColumn(t('Date'), flex: 1.4),
        DocColumn(t('Site'), flex: 2.2),
        DocColumn(t('Wages'), flex: 1.1, align: DocAlign.right),
        DocColumn(t('Allow.'), flex: 1.1, align: DocAlign.right),
        DocColumn(t('OT'), flex: 1, align: DocAlign.right),
        DocColumn(t('Total'), flex: 1.3, align: DocAlign.right),
        DocColumn(t('Status'), flex: 1, align: DocAlign.center),
      ],
      rows: [
        for (final x in f.rows)
          [
            DocCell(fmtDate(x.rec.date)),
            DocCell(d.siteOf(x.rec)),
            DocCell(inr(x.a.wage)),
            DocCell(inr(x.a.allowTotal)),
            DocCell(inr(x.a.ot)),
            DocCell(inr(x.a.total), bold: true),
            DocCell(x.rec.isPaid ? t('Paid') : t('Unpaid'), tone: x.rec.isPaid ? DocTone.ok : DocTone.warn),
          ],
      ],
      footer: f.rows.isEmpty ? null : [DocCell(t('Total'), bold: true), const DocCell(''), DocCell(inr(f.wages), bold: true), DocCell(inr(f.allow), bold: true), DocCell(inr(f.ot), bold: true), DocCell(inr(f.earned), bold: true), const DocCell('')],
    ),
    if (f.pays.isNotEmpty) ...[
      DocHeading(t('Payments')),
      DocTable(
        columns: [DocColumn(t('Date'), flex: 1.4), DocColumn(t('Period'), flex: 3), DocColumn(t('Balance'), flex: 1.4, align: DocAlign.right), DocColumn(t('Amount'), flex: 1.4, align: DocAlign.right)],
        rows: [
          for (final p in f.pays)
            [
              DocCell(fmtDate(p.createdAt)),
              p.isBonusOnly ? DocCell(bonusText(p)) : DocCell('${fmtDate(p.from)} – ${fmtDate(p.to)}', sub: '${dayText(p.days)}${p.bonus > 0 ? ' · ${bonusText(p)}' : ''}'),
              DocCell(p.carry == 0 ? '—' : (p.carry > 0 ? inr(p.carry) : t('Extra {amt}', {'amt': inr(-p.carry)})), tone: p.carry > 0 ? DocTone.warn : DocTone.muted),
              DocCell(inr(p.paidOut), bold: true),
            ],
        ],
        footer: [DocCell(t('Total paid'), bold: true), const DocCell(''), const DocCell(''), DocCell(inr(f.paid), bold: true)],
      ),
    ],
    if (f.leaves.isNotEmpty) DocParagraph('${t('Absent days')}: ${f.leaves.map((l) => fmtDate(l.date)).join(', ')}', tone: DocTone.muted),
    DocTotals([
      DocField(t('Total earned'), inr(f.earned)),
      if (f.bonus > 0) DocField(t('Bonus'), inr(f.bonus)),
      DocField(t('Paid so far'), inr(f.paid)),
      if (f.balance != 0) DocField(d.balanceLabel, inr(f.balance.abs()), tone: f.balance > 0 ? DocTone.warn : DocTone.normal),
      DocField(t('Wages to pay now'), inr(f.toPay), bold: true, tone: f.toPay > 0 ? DocTone.warn : DocTone.normal),
    ]),
    DocParagraph(t('Balance and wages to pay are up to today, not by period.'), tone: DocTone.muted),
    DocSignatures([t('Prepared by'), t('Employee signature')], names: ['', e.name]),
  ];
  return makeDoc(
    kind: 'employee-report',
    title: t('Employee wage statement'),
    number: docNumber('EMR', td, '${e.id}|${d.periodText}'),
    date: td,
    business: business,
    blocks: blocks,
    fileStem: 'employee-${safeFileName(e.name)}',
    subtitle: [e.name],
    today: td,
  );
}
