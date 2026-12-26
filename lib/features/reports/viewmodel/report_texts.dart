/// WhatsApp / Copy texts of the six reports (web `Rpt` summaries), cut at
/// 1 500 characters like the web.
library;

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/number_format.dart';
import '../../../data/models/site.dart';
import '../../../domain/figures.dart';
import '../../../domain/wages.dart';
import 'report_models.dart';

List<String> _head(String title, String filterText, String generatedOn) => [title, filterText, t('Generated {date}', {'date': fmtDate(generatedOn)}), ''];

String _cut(String s) => s.length > 1500 ? '${s.substring(0, 1480)}\n…' : s;

String _balText(double b, {bool prefix = true}) => b == 0
    ? t('Paid ✓')
    : b < 0
    ? t('Extra {amt}', {'amt': inr(-b)})
    : (prefix ? t('balance {amt}', {'amt': inr(b)}) : inr(b));

/// Text of any report (already cut to 1 500 characters).
String buildReportText(ReportData d, {required String generatedOn}) => _cut(switch (d) {
  OverviewReport() => _overview(d, generatedOn),
  LabourReport() => _labour(d, generatedOn),
  MaterialsReport() => _materials(d, generatedOn),
  SuppliersReport() => _suppliers(d, generatedOn),
  ProfitLossReport() => _profitLoss(d, generatedOn),
  WeeklyReport() => _weekly(d, generatedOn),
});

String _overview(OverviewReport d, String gen) {
  final o = d.figures;
  String pl(SiteFigures x) => x.profit >= 0 ? t('profit {amt}', {'amt': inr(x.profit.abs())}) : t('loss {amt}', {'amt': inr(x.profit.abs())});
  String cp(SiteFigures x) => x.site.isContract && (x.contract ?? 0) > 0 ? ', ${t('{p}% of contract received', {'p': pctOf(x.allContract, x.contract!)})}' : '';
  return [
    ..._head(t('SitePay – Overview of all sites'), d.filterText, gen),
    t('Sites: {n}', {'n': o.rows.length}) + (o.rows.isNotEmpty ? ' (${d.statusCounts})' : ''),
    t('Money received {amt}', {'amt': inr(o.received)}),
    t('Money spent {amt} (Labour {lab}, Materials {mat}, Other costs {oth})', {'amt': inr(o.spent), 'lab': inr(o.labour), 'mat': inr(o.materials), 'oth': inr(o.other)}),
    plText(o.profit),
    t('Still to receive {amt}', {'amt': inr(o.stillRecv)}),
    t('To collect from client {amt}', {'amt': inr(o.collect)}),
    t('Wages to pay {amt}', {'amt': inr(o.wages)}),
    t('Owe to shops {amt}', {'amt': inr(o.owe)}),
    '',
    if (d.rows.isNotEmpty) ...[
      t('Each site:'),
      for (final x in d.rows)
        t('{name} ({status}): {pl}, received {recv}, spent {spent}', {'name': x.site.name, 'status': t(SiteStatus.labelEn[x.site.effectiveStatus]!), 'pl': pl(x), 'recv': inr(x.received), 'spent': inr(x.cost)}) + cp(x),
    ],
    if (d.hasUnassigned) t('Not assigned to a site: spent {amt}', {'amt': inr(r2s(o.unStaff + o.unExp))}),
  ].join('\n');
}

double r2s(double v) => (v * 100).roundToDouble() / 100;

String _labour(LabourReport d, String gen) {
  final w = d.data;
  return [
    ..._head(t('SitePay – Wages'), d.filterText, gen),
    t('Total {total}, Paid {paid}, Balance {bal}', {'total': inr(w.tot.total), 'paid': inr(w.tot.paid), 'bal': inr(w.tot.balance)}),
    if (w.tot.bonus > 0) t('Bonus {amt}', {'amt': inr(w.tot.bonus)}),
    t('Employees fully paid {n} of {m}', {'n': w.nFull, 'm': w.nEmps}),
    '',
    for (final x in w.rows) '${t('{label}: {days}, total {total}, paid {paid}', {'label': x.label, 'days': dayText(x.days), 'total': inr(x.total), 'paid': inr(x.paid)})}, ${_balText(x.balance)}',
  ].join('\n');
}

String _materials(MaterialsReport d, String gen) {
  final e = d.data;
  return [
    ..._head(t('SitePay – Expenses'), d.filterText, gen),
    t('Total expenses {total}, Our cost {our}, Recover {rec}, Bought on credit {cr}', {'total': inr(e.tot.total), 'our': inr(e.tot.our), 'rec': inr(e.tot.rec), 'cr': inr(e.tot.credit)}),
    t('To recover (all time) {amt}, Recovered {rcv}', {'amt': inr(e.outTotal), 'rcv': inr(e.recovered)}),
    '',
    for (final x in e.rows) t('{label}: {n} items, total {total}, our cost {our}, recover {rec}, credit {cr}', {'label': x.label, 'n': x.count, 'total': inr(x.total), 'our': inr(x.our), 'rec': inr(x.rec), 'cr': inr(x.credit)}),
    if (e.out.isNotEmpty) ...['', t('To recover by site:'), for (final x in e.out) '${x.site.name}: ${inr(x.amt)}'],
  ].join('\n');
}

String _suppliers(SuppliersReport d, String gen) {
  final s = d.data;
  return [
    ..._head(t('SitePay – Suppliers'), t('Balances are all time'), gen),
    t('Bought on credit {credit}, Paid so far {paid}, Still to pay {still}', {'credit': inr(s.totalCredit), 'paid': inr(s.totalPaid), 'still': inr(s.total)}) +
        (s.advance > 0 ? ', ${t('Advance paid {amt}', {'amt': inr(s.advance)})}' : ''),
    '',
    for (final x in s.all)
      '${x.name}: ${x.still > 0
          ? t('still to pay {amt}', {'amt': inr(x.still)})
          : x.advance > 0
          ? t('advance paid {amt}', {'amt': inr(x.advance)})
          : t('settled')} (${t('credit {credit}, paid {paid}', {'credit': inr(x.credit), 'paid': inr(x.paid)})})',
  ].join('\n');
}

String _profitLoss(ProfitLossReport d, String gen) => [
  ..._head(t('SitePay – All sites profit / loss'), d.filterText, gen),
  ..._plLines(d),
].join('\n');

List<String> _plLines(ProfitLossReport d) => [
  for (final x in d.rows)
    '${t('{name}: received {recv}, labour {lab}, expenses {exp}', {'name': x.site.name, 'recv': inr(x.received), 'lab': inr(x.staff), 'exp': inr(x.exp)})}'
        '${x.pending > 0 ? ', ${t('to recover {amt}', {'amt': inr(x.pending)})}' : ''}'
        ', ${plText(x.profit)}',
  if (d.hasUnassigned) t('Not assigned to a site: labour {lab}, expenses {exp}', {'lab': inr(d.unStaff), 'exp': inr(d.unExp)}),
  '',
  t('Total received {amt}', {'amt': inr(d.received)}),
  t('Total labour cost {amt}', {'amt': inr(d.staff)}),
  t('Total expenses {amt}', {'amt': inr(d.exp)}),
  t('To recover {amt}', {'amt': inr(d.recover)}),
  plText(d.profit),
  t('Cost = labour + recorded expenses.'),
];

/// `20 Dec` (the date without the year, web `shortDate`).
String shortDate(String s) => fmtDate(s).replaceFirst(RegExp(r' \d{4}$'), '');

String _weekly(WeeklyReport d, String gen) => [
  ..._head(t('SitePay – Weekly summary'), d.filterText, gen),
  for (final w in d.weeks)
    '${shortDate(w.range.from!)} – ${shortDate(w.range.to!)}: ${t('paid to {a}/{b}, earned {earned}, paid {paid}', {'a': w.nPaid, 'b': w.n, 'earned': inr(w.earned), 'paid': inr(w.paid)})}, ${_balText(w.balance)}',
].join('\n');
