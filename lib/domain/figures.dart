/// Site / overall money figures (web `siteFigures`, `overallFigures`,
/// `useSiteStats`) and small expense helpers.
library;

import '../core/l10n/l10n.dart';
import '../core/utils/js_compat.dart';
import '../core/utils/number_format.dart';
import '../data/models/app_state.dart';
import '../data/models/money.dart';
import '../data/models/site.dart';
import 'calc.dart';
import 'filters.dart';
import 'suppliers.dart';
import 'wages.dart';

/// default billable flag for a new expense (web `defaultBillable`):
/// material on a site whose contract does not include materials.
bool defaultBillable(String cat, Site? site) => site != null && cat == 'material' && !site.matIncluded;

/// An expense counts as "to recover" only if billable and its site still exists.
bool isRecover(Expense e, Set<String>? siteSet) =>
    e.billable && e.siteId != null && e.siteId!.isNotEmpty && (siteSet == null || siteSet.contains(e.siteId));

/// Percentage rounded like the web `pctOf` (0 when b <= 0).
int pctOf(double a, double b) => b > 0 ? jsRound((num0(a) / b) * 100).toInt() : 0;

class SiteFigures {
  SiteFigures({
    required this.site,
    required this.received,
    required this.allContract,
    required this.allExtra,
    required this.wages,
    required this.allow,
    required this.ot,
    required this.staff,
    required this.exp,
    required this.expBill,
    required this.byCat,
    required this.cost,
    required this.profit,
    required this.pendingRaw,
    required this.pending,
    required this.over,
    required this.collect,
    this.bonus = 0,
    this.contract,
    this.balance,
    this.expected,
  });

  final Site site;

  /// Received in the period (all kinds).
  final double received;

  /// All-time received for the contract / extra kind.
  final double allContract;
  final double allExtra;
  final double wages;
  final double allow;
  final double ot;

  /// Bonuses booked on this site.
  final double bonus;

  /// Labour cost = wages + allowances + OT + bonuses.
  final double staff;
  final double exp;
  final double expBill;
  final Map<String, double> byCat;

  /// staff + expenses.
  final double cost;
  final double profit;
  final double pendingRaw;

  /// To recover from the client (>= 0).
  final double pending;

  /// Extra received beyond what was recoverable (>= 0).
  final double over;

  /// profit + pending ("profit if everything is collected").
  final double collect;

  /// Contract sites only.
  final double? contract;
  final double? balance;
  final double? expected;
}

SiteFigures siteFigures(AppState state, CalcFn calc, Site site, Filters f, DateRange r, Set<String> siteSet) {
  final mine = state.siteReceipts.where((x) => x.siteId == site.id).toList();
  var recv = 0.0;
  for (final x in mine) {
    if (r.contains(x.date)) recv += num0(x.amount);
  }
  final received = r2(recv);
  final allContract = r2(mine.where((x) => !x.isExtra).fold<double>(0, (s, x) => s + num0(x.amount)));
  final allExtra = r2(mine.where((x) => x.isExtra).fold<double>(0, (s, x) => s + num0(x.amount)));
  final f2 = f.copyWith(siteIds: const [], payBy: 'all', supKeys: const []);
  var wages = 0.0, allow = 0.0, ot = 0.0;
  for (final rec in state.attendance) {
    if (rec.siteId != site.id || !recMatch(rec, f2, r, siteSet)) continue;
    final a = calc(rec);
    wages += a.wage;
    allow += a.allowTotal;
    ot += a.ot;
  }
  wages = r2(wages);
  allow = r2(allow);
  ot = r2(ot);
  final bonus = r2(bonusesFor(state, f2, r, siteSet).where((p) => p.bonusSiteId == site.id).fold<double>(0, (s, p) => s + p.bonus));
  final staff = r2(wages + allow + ot + bonus);
  var exp = 0.0, expBill = 0.0, allBill = 0.0;
  final byCat = <String, double>{for (final k in ExpCat.keys) k: 0};
  for (final e in state.expenses) {
    if (e.siteId != site.id) continue;
    if (e.billable) allBill += num0(e.amount);
    if (!expMatch(e, f2, r, siteSet)) continue;
    exp += num0(e.amount);
    byCat[e.category] = (byCat[e.category] ?? 0) + num0(e.amount);
    if (e.billable) expBill += num0(e.amount);
  }
  exp = r2(exp);
  expBill = r2(expBill);
  for (final k in ExpCat.keys) {
    byCat[k] = r2(byCat[k]!);
  }
  final cost = r2(staff + exp);
  final pendingRaw = r2(allBill - allExtra);
  final profit = r2(received - cost);
  final pending = pendingRaw > 0 ? pendingRaw : 0.0;
  double? contract, balance, expected;
  if (site.isContract) {
    contract = site.contractAmount ?? 0;
    balance = r2(contract - allContract);
    expected = r2(contract + expBill - cost);
  }
  return SiteFigures(
    site: site,
    received: received,
    allContract: allContract,
    allExtra: allExtra,
    wages: wages,
    allow: allow,
    ot: ot,
    bonus: bonus,
    staff: staff,
    exp: exp,
    expBill: expBill,
    byCat: byCat,
    cost: cost,
    profit: profit,
    pendingRaw: pendingRaw,
    pending: pending,
    over: -pendingRaw > 0 ? -pendingRaw : 0.0,
    collect: r2(profit + pending),
    contract: contract,
    balance: balance,
    expected: expected,
  );
}

class OverallFigures {
  OverallFigures({
    required this.rows,
    required this.showUn,
    required this.unStaff,
    required this.unExp,
    required this.labour,
    required this.byCat,
    required this.materials,
    required this.other,
    required this.received,
    required this.spent,
    required this.profit,
    required this.stillRecv,
    required this.collect,
    required this.wages,
    required this.owe,
    required this.counts,
  });
  final List<SiteFigures> rows;
  final bool showUn;
  final double unStaff;
  final double unExp;
  final double labour;
  final Map<String, double> byCat;
  final double materials;
  final double other;
  final double received;
  final double spent;
  final double profit;
  final double stillRecv;
  final double collect;

  /// Wages to pay (matching unpaid days + balances, per employee >= 0).
  final double wages;

  /// Owe to shops (suppliers, all time).
  final double owe;

  /// Sites per status.
  final Map<String, int> counts;
}

OverallFigures overallFigures(AppState state, CalcFn calc, Filters f, DateRange r, Set<String> siteSet) {
  final rows = state.sites
      .where((s) => f.siteIds.isEmpty || f.siteIds.contains(s.id))
      .map((s) => siteFigures(state, calc, s, f, r, siteSet))
      .toList();
  final showUn = f.siteIds.isEmpty || f.siteIds.contains('none');
  final byCat = <String, double>{for (final k in ExpCat.keys) k: 0};
  var labour = 0.0, unStaff = 0.0, unExp = 0.0;
  for (final x in rows) {
    labour += x.staff;
    for (final k in ExpCat.keys) {
      byCat[k] = byCat[k]! + num0(x.byCat[k]);
    }
  }
  if (showUn) {
    for (final rec in state.attendance) {
      if (recSite(rec.siteId, siteSet) == 'none' && recMatch(rec, f, r, siteSet)) unStaff += calc(rec).total;
    }
    for (final p in bonusesFor(state, f, r, siteSet)) {
      if (recSite(p.bonusSiteId, siteSet) == 'none') unStaff += p.bonus;
    }
    final fe = f.copyWith(payBy: 'all', supKeys: const []);
    for (final e in state.expenses) {
      if (recSite(e.siteId, siteSet) == 'none' && expMatch(e, fe, r, siteSet)) {
        final a = num0(e.amount);
        unExp += a;
        byCat[e.category] = (byCat[e.category] ?? 0) + a;
      }
    }
  }
  labour = r2(labour + unStaff);
  for (final k in ExpCat.keys) {
    byCat[k] = r2(byCat[k]!);
  }
  var expTotal = 0.0;
  for (final k in ExpCat.keys) {
    expTotal += byCat[k]!;
  }
  expTotal = r2(expTotal);
  final materials = byCat['material']!;
  final other = r2(expTotal - materials);
  final received = r2(rows.fold<double>(0, (t, x) => t + x.received));
  final spent = r2(labour + expTotal);
  final stillRecv = r2(rows.fold<double>(
      0, (t, x) => t + (x.site.isContract && x.site.effectiveStatus != SiteStatus.cancelled ? ((x.balance ?? 0) > 0 ? x.balance! : 0) : 0)));
  final collect = r2(rows.fold<double>(0, (t, x) => t + x.pending));
  final empIds = {for (final e in state.employees) e.id};
  final fu = f.copyWith(status: 'unpaid');
  // wages to pay = per employee: matching unpaid days + balance, never below 0
  final per = <String, double>{};
  final bm = balanceMap(state);
  for (final rec in state.attendance) {
    if (empIds.contains(rec.employeeId) && recMatch(rec, fu, r, siteSet)) {
      per[rec.employeeId] = (per[rec.employeeId] ?? 0) + calc(rec).total;
    }
  }
  if (f.siteIds.isEmpty) {
    for (final id in bm.keys) {
      if (empIds.contains(id) && (f.empIds.isEmpty || f.empIds.contains(id))) {
        per[id] = (per[id] ?? 0) + bm[id]!;
      }
    }
  }
  var wages = 0.0;
  for (final id in per.keys) {
    final v = r2(per[id]!);
    wages += v > 0 ? v : 0;
  }
  final counts = <String, int>{for (final k in SiteStatus.all) k: 0};
  for (final x in rows) {
    counts[x.site.effectiveStatus] = counts[x.site.effectiveStatus]! + 1;
  }
  return OverallFigures(
    rows: rows,
    showUn: showUn,
    unStaff: r2(unStaff),
    unExp: r2(unExp),
    labour: labour,
    byCat: byCat,
    materials: materials,
    other: other,
    received: received,
    spent: spent,
    profit: r2(received - spent),
    stillRecv: stillRecv,
    collect: collect,
    wages: r2(wages),
    owe: suppliersDue(state).total,
    counts: counts,
  );
}

/// Quick per-site stats shown on Sites cards / forms (web `useSiteStats`).
class SiteStats {
  const SiteStats({
    required this.received,
    required this.contractRecv,
    required this.extraRecv,
    required this.cost,
    required this.exp,
    required this.bill,
    required this.balance,
    required this.recoverRaw,
    required this.recover,
    required this.over,
    required this.profit,
  });
  final double received;
  final double contractRecv;
  final double extraRecv;
  final double cost;
  final double exp;
  final double bill;

  /// Contract sites only.
  final double? balance;
  final double recoverRaw;
  final double recover;
  final double over;
  final double profit;
}

SiteStats siteStats(AppState state, CalcFn calc, Site site) {
  var contractRecv = 0.0, extraRecv = 0.0, exp = 0.0, bill = 0.0;
  for (final r in state.siteReceipts) {
    if (r.siteId != site.id) continue;
    if (r.isExtra) {
      extraRecv += num0(r.amount);
    } else {
      contractRecv += num0(r.amount);
    }
  }
  for (final e in state.expenses) {
    if (e.siteId != site.id) continue;
    exp += num0(e.amount);
    if (e.billable) bill += num0(e.amount);
  }
  final received = r2(contractRecv + extraRecv);
  final cost = r2(state.attendance.where((r) => r.siteId == site.id).fold<double>(0, (s, r) => s + calc(r).total) +
      state.payouts.where((p) => p.bonusSiteId == site.id).fold<double>(0, (s, p) => s + p.bonus));
  final balance = site.isContract ? r2((site.contractAmount ?? 0) - contractRecv) : null;
  exp = r2(exp);
  final recoverRaw = r2(bill - extraRecv);
  return SiteStats(
    received: received,
    contractRecv: r2(contractRecv),
    extraRecv: r2(extraRecv),
    cost: cost,
    exp: exp,
    bill: r2(bill),
    balance: balance,
    recoverRaw: recoverRaw,
    recover: recoverRaw > 0 ? recoverRaw : 0,
    over: -recoverRaw > 0 ? -recoverRaw : 0,
    profit: r2(received - cost - exp),
  );
}

/// Cost split slice for donut charts (web `costSlices`).
class CostSlice {
  const CostSlice(this.key, this.label, this.color, this.value);
  final String key;
  final String label;

  /// Hex colour used by the web charts.
  final int color;
  final double value;
}

const List<(String, String, int)> costSliceDefs = [
  ('labour', 'Labour', 0xFF0369A1),
  ('material', 'Materials', 0xFFB45309),
  ('vehicle', 'Vehicle', 0xFF0F766E),
  ('utility', 'Utilities', 0xFF7C3AED),
  ('rent', 'Rent', 0xFFBE123C),
  ('other', 'Other', 0xFF57534E),
];

List<CostSlice> costSlices(double labour, Map<String, double>? byCat) => [
      for (final (k, l, c) in costSliceDefs)
        CostSlice(k, t(l), c, k == 'labour' ? num0(labour) : num0(byCat?[k])),
    ];

/// Profit / loss word (web `plText`).
String plText(double p) => p >= 0 ? t('Profit {amt}', {'amt': _i(p.abs())}) : t('Loss {amt}', {'amt': _i(p.abs())});
String _i(double v) => inr(v);
