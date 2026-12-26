/// Aggregates behind the Reports tab (Labour, Materials & costs, Weekly, one
/// site, one supplier) and the per-employee report. Pure functions of the state.
library;

import '../core/l10n/l10n.dart';
import '../core/utils/collections.dart';
import '../core/utils/dates.dart';
import '../core/utils/js_compat.dart';
import '../data/models/app_state.dart';
import '../data/models/attendance.dart';
import '../data/models/employee.dart';
import '../data/models/money.dart';
import '../data/models/payout.dart';
import '../data/models/site.dart';
import 'calc.dart';
import 'figures.dart';
import 'filters.dart';
import 'suppliers.dart';
import 'wages.dart';

// ---------------------------------------------------------------- Labour ----

class WorkRow {
  WorkRow(this.key, this.label);
  final String key;
  final String label;
  int days = 0;
  double wages = 0;
  double allow = 0;
  double ot = 0;

  /// Bonuses: part of [total], and always paid.
  double bonus = 0;
  double total = 0;
  double paid = 0;
  double balance = 0;
  void addBonus(double v) {
    bonus += v;
    total += v;
    paid += v;
  }

  WorkRow finish() {
    wages = r2(wages);
    allow = r2(allow);
    ot = r2(ot);
    bonus = r2(bonus);
    total = r2(total);
    paid = r2(paid);
    balance = r2(total - paid);
    return this;
  }
}

class WorkChartItem {
  const WorkChartItem(this.label, this.value);
  final String label;
  final double value;
}

class WorkReportData {
  const WorkReportData({
    required this.rows,
    required this.tot,
    required this.nFull,
    required this.nEmps,
    required this.chart,
    required this.count,
  });
  final List<WorkRow> rows;
  final WorkRow tot;
  final int nFull;
  final int nEmps;
  final List<WorkChartItem> chart;

  /// Number of matching attendance records and bonuses (0 => "no match" screen).
  final int count;
}

/// Labour ("Wages") report grouped by `emp` | `site` | `day`.
WorkReportData workReport(AppState state, Filters f, DateRange r, String group) {
  final books = Books(state);
  final pinfo = payInfo(state);
  final siteSet = books.siteSet;
  final recs = state.attendance.where((rec) => recMatch(rec, f, r, siteSet)).toList();
  final siteName = {for (final s in state.sites) s.id: s.name};
  final gm = <String, WorkRow>{};
  final em = <String, ({double total, double paid})>{};
  final tt = WorkRow('', '');
  WorkRow rowOf(String empId, String? siteId, String date) {
    String key, label;
    if (group == 'emp') {
      key = empId;
      final e = books.empMap[empId];
      label = e != null ? (e.active ? e.name : t('{name} (Inactive)', {'name': e.name})) : t('Unknown');
    } else if (group == 'site') {
      key = recSite(siteId, siteSet);
      label = key == 'none' ? t('No site') : (siteName[key] ?? '');
    } else {
      key = date;
      label = fmtDate(date);
    }
    return gm.putIfAbsent(key, () => WorkRow(key, label));
  }

  for (final rec in recs) {
    final a = books.calc(rec);
    final paid = paidOf(pinfo, rec, a);
    final x = rowOf(rec.employeeId, rec.siteId, rec.date);
    for (final o in [x, tt]) {
      o.days++;
      o.wages += a.wage;
      o.allow += a.allowTotal;
      o.ot += a.ot;
      o.total += a.total;
      o.paid += paid;
    }
    final y = em[rec.employeeId] ?? (total: 0.0, paid: 0.0);
    em[rec.employeeId] = (total: y.total + a.total, paid: y.paid + paid);
  }
  final bonuses = bonusesFor(state, f, r, siteSet).toList();
  for (final p in bonuses) {
    rowOf(p.employeeId, p.bonusSiteId, p.createdAt).addBonus(p.bonus);
    tt.addBonus(p.bonus);
    final y = em[p.employeeId] ?? (total: 0.0, paid: 0.0);
    em[p.employeeId] = (total: y.total + p.bonus, paid: y.paid + p.bonus);
  }
  var rows = gm.values.map((o) => o.finish()).toList();
  if (group == 'day') {
    rows = sortedStable(rows, (a, b) => b.key.compareTo(a.key));
  } else if (group == 'site') {
    rows = sortedStable(rows, (a, b) {
      final c = (a.key == 'none' ? 1 : 0) - (b.key == 'none' ? 1 : 0);
      return c != 0 ? c : jsLocaleCompare(a.label, b.label);
    });
  } else {
    rows = sortedStable(rows, (a, b) => jsLocaleCompare(a.label, b.label));
  }
  final nFull = em.values.where((y) => r2(y.total - y.paid) <= 0).length;
  final byTotal = sortedStable(rows, (a, b) => cmpNum(b.total, a.total));
  final chart = byTotal.take(15).map((x) => WorkChartItem(x.label, x.total)).toList();
  if (byTotal.length > 15) {
    final rest = byTotal.skip(15).fold<double>(0, (s, x) => s + x.total);
    chart.add(WorkChartItem(t('Others'), r2(rest)));
  }
  return WorkReportData(rows: rows, tot: tt.finish(), nFull: nFull, nEmps: em.length, chart: chart, count: recs.length + bonuses.length);
}

// -------------------------------------------------------------- Expenses ----

class ExpRow {
  ExpRow(this.key, this.label);
  final String key;
  final String label;
  int count = 0;
  double total = 0;
  double rec = 0;
  double credit = 0;
  double our = 0;
  ExpRow finish() {
    total = r2(total);
    rec = r2(rec);
    credit = r2(credit);
    our = r2(total - rec);
    return this;
  }
}

class SiteAmount {
  const SiteAmount(this.site, this.amt);
  final Site site;
  final double amt;
}

class ExpensesReportData {
  const ExpensesReportData({
    required this.rows,
    required this.tot,
    required this.out,
    required this.outTotal,
    required this.recovered,
    required this.count,
  });
  final List<ExpRow> rows;
  final ExpRow tot;

  /// Outstanding "to recover" per site (all time).
  final List<SiteAmount> out;
  final double outTotal;
  final double recovered;
  final int count;
}

String monthLabel(String k) {
  final d = parseDate('$k-01');
  return '${monthNames()[d.month - 1]} ${d.year}';
}

/// Materials & costs report grouped by `cat` | `site` | `month` | `supplier`.
ExpensesReportData expensesReport(AppState state, Filters f, DateRange r, String group) {
  final siteSet = {for (final s in state.sites) s.id};
  final siteName = {for (final s in state.sites) s.id: s.name};
  final list = state.expenses.where((e) => expMatch(e, f, r, siteSet)).toList();
  final dn = supDisplay(state);
  final gm = <String, ExpRow>{};
  final tt = ExpRow('', '');
  for (final e in list) {
    final amt = num0(e.amount);
    final rec = isRecover(e, siteSet) ? amt : 0.0;
    final cr = expPay(e) == 'credit' ? amt : 0.0;
    String key, label;
    if (group == 'cat') {
      key = e.category;
      label = catLabel(key);
    } else if (group == 'site') {
      key = recSite(e.siteId, siteSet);
      label = key == 'none' ? t('No site') : (siteName[key] ?? '');
    } else if (group == 'supplier') {
      key = supKey(e.supplier);
      label = key.isNotEmpty ? (dn[key] ?? e.supplier) : t('No supplier');
    } else {
      key = e.date.substring(0, 7);
      label = monthLabel(key);
    }
    final x = gm.putIfAbsent(key, () => ExpRow(key, label));
    for (final o in [x, tt]) {
      o.count++;
      o.total += amt;
      o.rec += rec;
      o.credit += cr;
    }
  }
  var rows = gm.values.map((o) => o.finish()).toList();
  if (group == 'month') {
    rows = sortedStable(rows, (a, b) => b.key.compareTo(a.key));
  } else if (group == 'site') {
    rows = sortedStable(rows, (a, b) {
      final c = (a.key == 'none' ? 1 : 0) - (b.key == 'none' ? 1 : 0);
      return c != 0 ? c : jsLocaleCompare(a.label, b.label);
    });
  } else if (group == 'supplier') {
    rows = sortedStable(rows, (a, b) {
      final c = (a.key.isEmpty ? 1 : 0) - (b.key.isEmpty ? 1 : 0);
      if (c != 0) return c;
      final d = cmpNum(b.total, a.total);
      return d != 0 ? d : jsLocaleCompare(a.label, b.label);
    });
  } else {
    rows = sortedStable(rows, (a, b) => cmpNum(b.total, a.total));
  }
  // outstanding per site (all time, ignores period and category)
  final bill = <String, double>{};
  final extra = <String, double>{};
  for (final e in state.expenses) {
    if (e.billable && e.siteId != null) bill[e.siteId!] = (bill[e.siteId!] ?? 0) + num0(e.amount);
  }
  for (final x in state.siteReceipts) {
    if (x.isExtra) extra[x.siteId] = (extra[x.siteId] ?? 0) + num0(x.amount);
  }
  final sites = state.sites.where((s) => f.siteIds.isEmpty || f.siteIds.contains(s.id)).toList();
  final out = sortedStable(
    sites.map((s) => SiteAmount(s, r2((bill[s.id] ?? 0) - (extra[s.id] ?? 0)))).where((x) => x.amt > 0),
    (a, b) => cmpNum(b.amt, a.amt),
  );
  final outTotal = r2(out.fold<double>(0, (s, x) => s + x.amt));
  var recovered = 0.0;
  for (final x in state.siteReceipts) {
    if (!x.isExtra || !sites.any((s) => s.id == x.siteId)) continue;
    if (!r.contains(x.date)) continue;
    recovered += num0(x.amount);
  }
  return ExpensesReportData(rows: rows, tot: tt.finish(), out: out, outTotal: outTotal, recovered: r2(recovered), count: list.length);
}

// ---------------------------------------------------------------- Weekly ----

class WeekRow {
  const WeekRow({required this.range, required this.n, required this.nPaid, required this.earned, required this.paid, required this.balance});
  final DateRange range;
  final int n;
  final int nPaid;
  final double earned;
  final double paid;
  final double balance;
}

DateRange weekRange(String today, int back) {
  final dow = (jsWeekday(parseDate(today)) + 6) % 7;
  final from = addDays(today, -dow - 7 * back);
  return DateRange(from, addDays(from, 6));
}

/// Last 8 weeks, newest first (web `WeeklyReport`). [f] is the `rpt` filter.
List<WeekRow> weeklyReport(AppState state, Filters f, {String? today}) {
  final td = today ?? todayStr();
  final books = Books(state);
  final pinfo = payInfo(state);
  final fw = f.copyWith(period: 'all', from: '', to: '', status: 'all');
  final out = <WeekRow>[];
  for (var i = 0; i < 8; i++) {
    final wr = weekRange(td, i);
    final m = <String, ({double earned, double paid})>{};
    for (final rec in state.attendance) {
      if (!recMatch(rec, fw, wr, books.siteSet)) continue;
      final g = m[rec.employeeId] ?? (earned: 0.0, paid: 0.0);
      final a = books.calc(rec);
      m[rec.employeeId] = (earned: g.earned + a.total, paid: g.paid + paidOf(pinfo, rec, a));
    }
    for (final p in bonusesFor(state, fw, wr, books.siteSet)) {
      final g = m[p.employeeId] ?? (earned: 0.0, paid: 0.0);
      m[p.employeeId] = (earned: g.earned + p.bonus, paid: g.paid + p.bonus);
    }
    final rows = m.values.toList();
    final earned = r2(rows.fold<double>(0, (s, x) => s + x.earned));
    final paid = r2(rows.fold<double>(0, (s, x) => s + x.paid));
    out.add(WeekRow(
      range: wr,
      n: rows.length,
      nPaid: rows.where((x) => r2(x.earned - x.paid) <= 0).length,
      earned: earned,
      paid: paid,
      balance: r2(earned - paid),
    ));
  }
  return out;
}

// ------------------------------------------------------------ Site report ----

class LabelAmount {
  LabelAmount(this.key, this.label);
  final String key;
  final String label;
  int days = 0;
  int n = 0;
  double total = 0;
}

class SiteReportData {
  const SiteReportData({
    required this.g,
    required this.receipts,
    required this.exps,
    required this.workers,
    required this.workersDays,
    required this.workersTotal,
    required this.shops,
    required this.shopsTotal,
  });
  final SiteFigures g;
  final List<SiteReceipt> receipts;
  final List<Expense> exps;

  /// "Labour by worker" (full report).
  final List<LabelAmount> workers;
  final int workersDays;
  final double workersTotal;

  /// "Purchases by shop" (full report).
  final List<LabelAmount> shops;
  final double shopsTotal;
}

SiteReportData siteReport(AppState state, Site site, Filters f, DateRange r, {bool full = false}) {
  final books = Books(state);
  final siteSet = books.siteSet;
  final g = siteFigures(state, books.calc, site, f, r, siteSet);
  final receipts = sortedStable(
    state.siteReceipts.where((x) => x.siteId == site.id && r.contains(x.date)),
    (a, b) => b.date.compareTo(a.date),
  );
  final fe = f.copyWith(siteIds: const [], payBy: 'all', supKeys: const []);
  final exps = sortedStable(
    state.expenses.where((e) => e.siteId == site.id && expMatch(e, fe, r, siteSet)),
    (a, b) => b.date.compareTo(a.date),
  );
  var workers = <LabelAmount>[];
  var wDays = 0;
  var wTotal = 0.0;
  var shops = <LabelAmount>[];
  var shopsTotal = 0.0;
  if (full) {
    final f2 = f.copyWith(siteIds: const [], payBy: 'all', supKeys: const []);
    final m = <String, LabelAmount>{};
    LabelAmount worker(String id) => m.putIfAbsent(id, () => LabelAmount(id, books.empMap[id]?.name ?? t('Unknown')));
    for (final rec in state.attendance) {
      if (rec.siteId != site.id || !recMatch(rec, f2, r, siteSet)) continue;
      final a = books.calc(rec);
      final x = worker(rec.employeeId);
      x.days++;
      x.total += a.total;
      wDays++;
      wTotal += a.total;
    }
    for (final p in bonusesFor(state, f2, r, siteSet)) {
      if (p.bonusSiteId != site.id) continue;
      worker(p.employeeId).total += p.bonus;
      wTotal += p.bonus;
    }
    for (final x in m.values) {
      x.total = r2(x.total);
    }
    workers = sortedStable(m.values, (a, b) {
      final c = cmpNum(b.total, a.total);
      return c != 0 ? c : jsLocaleCompare(a.label, b.label);
    });
    wTotal = r2(wTotal);
    final dn = supDisplay(state);
    final sm = <String, LabelAmount>{};
    for (final e in exps) {
      final k = supKey(e.supplier);
      if (k.isEmpty) continue;
      final x = sm.putIfAbsent(k, () => LabelAmount(k, dn[k] ?? e.supplier));
      x.n++;
      x.total += num0(e.amount);
    }
    for (final x in sm.values) {
      x.total = r2(x.total);
    }
    shops = sortedStable(sm.values, (a, b) => cmpNum(b.total, a.total));
    shopsTotal = r2(shops.fold<double>(0, (s, x) => s + x.total));
  }
  return SiteReportData(
    g: g,
    receipts: receipts,
    exps: exps,
    workers: workers,
    workersDays: wDays,
    workersTotal: wTotal,
    shops: shops,
    shopsTotal: shopsTotal,
  );
}

// -------------------------------------------------------- Supplier detail ----

class SupplierDetailData {
  const SupplierDetailData({required this.sup, required this.buys, required this.pays, required this.buysTotal, required this.paysTotal});
  final SupplierRow? sup;
  final List<Expense> buys;
  final List<SupplierPayment> pays;
  final double buysTotal;
  final double paysTotal;
}

SupplierDetailData supplierDetail(AppState state, String key, Filters f, DateRange r) {
  SupplierRow? sup;
  for (final x in supplierLedger(state)) {
    if (x.key == key) sup = x;
  }
  final siteSet = {for (final s in state.sites) s.id};
  final f2 = f.copyWith(catIds: const [], payBy: 'all', supKeys: const []);
  final buys = sortedStable(
    state.expenses.where((e) => supKey(e.supplier) == key && expMatch(e, f2, r, siteSet)),
    (a, b) => b.date.compareTo(a.date),
  );
  final pays = sortedStable(
    state.supplierPayments.where((p) => supKey(p.supplier) == key && r.contains(p.date)),
    (a, b) => b.date.compareTo(a.date),
  );
  return SupplierDetailData(
    sup: sup,
    buys: buys,
    pays: pays,
    buysTotal: r2(buys.fold<double>(0, (t, x) => t + num0(x.amount))),
    paysTotal: r2(pays.fold<double>(0, (t, x) => t + num0(x.amount))),
  );
}

// --------------------------------------------------------- Employee report ----

class EmpDayRow {
  const EmpDayRow(this.rec, this.a);
  final AttendanceRecord rec;
  final CalcResult a;
}

class EmpSiteRow {
  EmpSiteRow(this.key, this.label);
  final String key;
  final String label;
  int days = 0;
  double total = 0;
}

class EmployeeReportData {
  const EmployeeReportData({
    required this.leaves,
    required this.rows,
    required this.bySite,
    required this.pays,
    required this.paid,
    required this.earned,
    required this.wages,
    required this.allow,
    required this.ot,
    required this.unpaidDays,
    required this.totalAll,
    required this.balance,
    required this.toPay,
    required this.unpaidAmt,
    this.bonus = 0,
  });
  final List<Leave> leaves;
  final List<EmpDayRow> rows;
  final List<EmpSiteRow> bySite;
  final List<Payout> pays;

  /// Money handed over in the period, bonuses included.
  final double paid;

  /// Bonuses given in the period (not part of [earned]).
  final double bonus;
  final double earned;
  final double wages;
  final double allow;
  final double ot;
  final double unpaidDays;
  final int totalAll;

  /// Balance (>0 owed, <0 advance), always "up to today".
  final double balance;

  /// Wages to pay now (max(0, unpaid + balance)).
  final double toPay;

  /// Unpaid days amount (all time).
  final double unpaidAmt;
}

/// One employee's numbers for [r] (web `EmpDetail` memo). Balance and "to pay"
/// are always up to today, not by period.
EmployeeReportData employeeReport(AppState state, Employee emp, DateRange r) {
  final books = Books(state);
  final sites = {for (final x in state.sites) x.id: x.name};
  final mine = sortedStable(state.attendance.where((a) => a.employeeId == emp.id), (a, b) => b.date.compareTo(a.date));
  final recs = mine.where((a) => r.contains(a.date)).toList();
  var earned = 0.0, unpaidDays = 0.0, wSum = 0.0, alSum = 0.0, otSum = 0.0;
  final bs = <String, EmpSiteRow>{};
  final rows = <EmpDayRow>[];
  for (final rec in recs) {
    final a = books.calc(rec);
    earned += a.total;
    wSum += a.wage;
    alSum += a.allowTotal;
    otSum += a.ot;
    if (!rec.isPaid) unpaidDays += a.total;
    final key = (rec.siteId != null && (sites[rec.siteId] ?? '').isNotEmpty) ? rec.siteId! : 'none';
    final x = bs.putIfAbsent(key, () => EmpSiteRow(key, key == 'none' ? t('No site') : sites[key]!));
    x.days++;
    x.total += a.total;
    rows.add(EmpDayRow(rec, a));
  }
  for (final x in bs.values) {
    x.total = r2(x.total);
  }
  final bySite = sortedStable(bs.values, (a, b) {
    final c = cmpNum(b.total, a.total);
    return c != 0 ? c : jsLocaleCompare(a.label, b.label);
  });
  // .slice().reverse().sort(createdAt desc) = newest first, equal dates: latest added first
  final pays = sortedStable(
    state.payouts.where((p) => p.employeeId == emp.id && r.contains(p.createdAt)).toList().reversed,
    (a, b) => b.createdAt.compareTo(a.createdAt),
  );
  final paid = r2(pays.fold<double>(0, (s, p) => s + p.paidOut));
  final leaves = sortedStable(
    state.leaves.where((l) => l.employeeId == emp.id && r.contains(l.date)),
    (a, b) => b.date.compareTo(a.date),
  );
  final bal = balanceMap(state)[emp.id] ?? 0;
  final due = wagesDue(state)[emp.id] ?? 0;
  final unpaidAmt = r2(state.attendance.fold<double>(0, (s, x) => (x.employeeId == emp.id && !x.isPaid) ? s + books.calc(x).total : s));
  return EmployeeReportData(
    leaves: leaves,
    rows: rows,
    bySite: bySite,
    pays: pays,
    paid: paid,
    bonus: r2(pays.fold<double>(0, (s, p) => s + p.bonus)),
    earned: r2(earned),
    wages: r2(wSum),
    allow: r2(alSum),
    ot: r2(otSum),
    unpaidDays: r2(unpaidDays),
    totalAll: mine.length,
    balance: bal,
    toPay: due,
    unpaidAmt: unpaidAmt,
  );
}
