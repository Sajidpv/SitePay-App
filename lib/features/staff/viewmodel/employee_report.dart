/// Report of ONE employee: the data object shared by the Report tab, the
/// WhatsApp / Copy text and the PDF (rendered later by the Reports feature).
///
/// ```dart
/// final d = EmployeeReportData.of(repo.state, emp, Filters(period: 'month'));
/// final text = buildEmployeeReportText(d);          // WhatsApp / Copy (same text as the web)
/// ```
library;

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/number_format.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/employee.dart';
import '../../../domain/filters.dart';
import '../../../domain/reports.dart' as dom;
import '../../../domain/wages.dart';

/// Everything about one employee for a period. Numbers come from the domain
/// ([figures] = `employeeReport`), never recomputed here.
class EmployeeReportData {
  const EmployeeReportData({required this.employee, required this.filters, required this.figures, required this.siteNames, required this.generatedOn});

  /// Builds the report of [emp] for the period of [f] (balance and "wages to
  /// pay" are always up to today, not by period).
  factory EmployeeReportData.of(AppState state, Employee emp, Filters f, {String? today}) => EmployeeReportData(
    employee: emp,
    filters: f,
    figures: dom.employeeReport(state, emp, periodRange(f, today: today)),
    siteNames: {for (final s in state.sites) s.id: s.name},
    generatedOn: today ?? todayStr(),
  );

  final Employee employee;

  /// Only the period fields matter.
  final Filters filters;

  /// Domain numbers: rows, bySite, pays, leaves, earned, wages, allow, ot, paid, balance, toPay.
  final dom.EmployeeReportData figures;
  final Map<String, String> siteNames;

  /// `YYYY-MM-DD` the report is generated on.
  final String generatedOn;

  /// "This month", "5 Dec 2026 – 12 Dec 2026", "All time" (translated).
  String get periodText => periodLabel(filters);

  /// "1 Dec 2026 – 31 Dec 2026" or "All dates".
  String get rangeText {
    final r = periodRange(filters, today: generatedOn);
    return r.hasFrom && r.hasTo ? '${fmtDate(r.from)} – ${fmtDate(r.to)}' : t('All dates');
  }

  bool get isAdvance => figures.balance < 0;

  /// "Advance" / "Balance owed".
  String get balanceLabel => isAdvance ? t('Advance') : t('Balance owed');

  /// Site name of a record or "No site".
  String siteOf(AttendanceRecord r) {
    final id = r.siteId;
    final n = id == null ? null : siteNames[id];
    return (n != null && n.isNotEmpty) ? n : t('No site');
  }

  int get daysWorked => figures.rows.length;
}

/// One tile of the report's number grid.
class ReportTile {
  const ReportTile(this.id, this.label, this.value, {this.money = true, this.warn = false});
  final String id;

  /// Translated label.
  final String label;
  final num value;

  /// `false` = a count ("Days worked").
  final bool money;

  /// Amber (balance owed / wages to pay).
  final bool warn;

  /// What the tile shows: `₹1,600` or `3`.
  String get text => money ? inr(value) : value.toInt().toString();
}

/// The eight tiles of the Report tab, in display order (same as the web):
/// Days worked · Total earned · Wages · Allowances · Overtime · Paid so far ·
/// Balance owed/Advance · Wages to pay now.
List<ReportTile> reportTiles(EmployeeReportData d) {
  final f = d.figures;
  return [
    ReportTile('days', t('Days worked'), d.daysWorked, money: false),
    ReportTile('earned', t('Total earned'), f.earned),
    ReportTile('wages', t('Wages'), f.wages),
    ReportTile('allow', t('Allowances'), f.allow),
    ReportTile('ot', t('Overtime'), f.ot),
    if (f.bonus > 0) ReportTile('bonus', t('Bonus'), f.bonus),
    ReportTile('paid', t('Paid so far'), f.paid),
    ReportTile('balance', d.balanceLabel, f.balance.abs(), warn: f.balance > 0),
    ReportTile('topay', t('Wages to pay now'), f.toPay, warn: f.toPay > 0),
  ];
}

/// WhatsApp / Copy text of the report: line by line the text of the web app
/// (`EmpDetail` summary), cut at 1 500 characters like the web `Rpt`.
String buildEmployeeReportText(EmployeeReportData d, {int recentDays = 12}) {
  final f = d.figures;
  final bal = f.balance;
  final lines = <String>[
    t('SitePay – Employee: {name}', {'name': d.employee.name}),
    '',
    t('Generated {date}', {'date': fmtDate(d.generatedOn)}),
    '',
    d.periodText,
    t('Days worked {days}, Total earned {amt}', {'days': d.daysWorked, 'amt': inr(f.earned)}),
    t('Wages {wages}, Allowances {allow}, OT {ot}', {'wages': inr(f.wages), 'allow': inr(f.allow), 'ot': inr(f.ot)}),
    if (f.bonus > 0) t('Bonus {amt}', {'amt': inr(f.bonus)}),
    t('Paid so far {amt}', {'amt': inr(f.paid)}) + (bal != 0 ? ', ${balText(bal)}' : ''),
    t('Wages to pay {amt}', {'amt': inr(f.toPay)}),
    '',
    for (final x in f.bySite) '${x.label}: ${dayText(x.days)}, ${inr(x.total)}',
    if (f.rows.isNotEmpty) ...[
      '',
      t('Recent days:'),
      for (final x in f.rows.take(recentDays)) '${fmtDate(x.rec.date)} ${d.siteOf(x.rec)} ${inr(x.a.total)}${x.rec.isPaid ? ' [${t('Paid')}]' : ''}',
    ],
  ];
  final s = lines.join('\n');
  return s.length > 1500 ? '${s.substring(0, 1480)}\n…' : s;
}
