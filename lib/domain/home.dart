/// Home tab numbers: summary, today's attendance, charts and insights
/// (web `HomeSummary`, `TodayCard`, `Home`, `NavBar` badges, `shouldPrompt`).
library;

import '../core/l10n/l10n.dart';
import '../core/utils/collections.dart';
import '../core/utils/dates.dart';
import '../core/utils/js_compat.dart';
import '../core/utils/number_format.dart';
import '../data/models/app_state.dart';
import '../data/models/attendance.dart';
import '../data/models/employee.dart';
import 'calc.dart';
import 'figures.dart';
import 'filters.dart';
import 'suppliers.dart';
import 'wages.dart';

/// "Needs attention" row of the Home summary.
class AttentionItem {
  const AttentionItem(this.kind, this.text, {this.siteId});

  /// `loss` | `wages` | `owe` | `collect`
  final String kind;
  final String text;
  final String? siteId;
}

class HomeSummaryData {
  const HomeSummaryData({required this.all, required this.cur, required this.nSites, required this.nProfit, required this.nLoss, required this.attention});
  final OverallFigures all;

  /// Month or all-time, per `Filters.range`.
  final OverallFigures cur;
  final int nSites;
  final int nProfit;
  final int nLoss;
  final List<AttentionItem> attention;
}

/// Home summary card. [range] = `month` | `all` (the `home` filter).
HomeSummaryData homeSummary(AppState state, {String range = 'month', String? today}) {
  final books = Books(state);
  const fAll = Filters();
  final all = overallFigures(state, books.calc, fAll, DateRange.none, books.siteSet);
  final fM = fAll.copyWith(period: 'month');
  final cur = range != 'all' ? overallFigures(state, books.calc, fM, periodRange(fM, today: today), books.siteSet) : all;
  final nProfit = all.rows.where((x) => x.profit > 0).length;
  final nLoss = all.rows.where((x) => x.profit < 0).length;
  final losers = sortedStable(all.rows.where((x) => x.profit < 0), (a, b) => cmpNum(a.profit, b.profit));
  final attn = <AttentionItem>[];
  if (losers.isNotEmpty) {
    final l0 = losers.first;
    attn.add(AttentionItem(
      'loss',
      losers.length > 1
          ? t('{name} is in loss {amt} (+{n} more)', {'name': l0.site.name, 'amt': inr(-l0.profit), 'n': losers.length - 1})
          : t('{name} is in loss {amt}', {'name': l0.site.name, 'amt': inr(-l0.profit)}),
      siteId: l0.site.id,
    ));
  }
  if (all.wages > 0) attn.add(AttentionItem('wages', t('Wages to pay {amt}', {'amt': inr(all.wages)})));
  if (all.owe > 0) attn.add(AttentionItem('owe', t('Owe to shops {amt}', {'amt': inr(all.owe)})));
  if (all.collect > 0) attn.add(AttentionItem('collect', t('To collect from client {amt}', {'amt': inr(all.collect)})));
  return HomeSummaryData(all: all, cur: cur, nSites: all.rows.length, nProfit: nProfit, nLoss: nLoss, attention: attn.take(3).toList());
}

class TodayData {
  const TodayData({required this.recs, required this.wages, required this.ot, required this.active, required this.absent, required this.unmarked, required this.people});
  final List<AttendanceRecord> recs;
  final double wages;
  final double ot;

  /// Active employees.
  final int active;
  final int absent;
  final int unmarked;

  /// Employees present today (records whose employee exists).
  final List<Employee> people;
}

TodayData todayData(AppState state, {String? today}) {
  final td = today ?? todayStr();
  final books = Books(state);
  final recs = state.attendance.where((r) => r.date == td).toList();
  var wages = 0.0, ot = 0.0;
  for (final r in recs) {
    final a = books.calc(r);
    wages += a.total;
    ot += a.ot;
  }
  final act = state.employees.where((e) => e.active).toList();
  final present = {for (final r in recs) r.employeeId};
  final absent = act.where((e) => !present.contains(e.id) && state.hasLeave(e.id, td)).length;
  final unmarked = act.where((e) => !present.contains(e.id) && !state.hasLeave(e.id, td)).length;
  final people = [for (final r in recs) if (books.empMap[r.employeeId] != null) books.empMap[r.employeeId]!];
  return TodayData(recs: recs, wages: r2(wages), ot: r2(ot), active: act.length, absent: absent, unmarked: unmarked, people: people);
}

class DayCost {
  DayCost(this.date);
  final String date;
  double cost = 0;
  int count = 0;
}

class HomeInsight {
  const HomeInsight(this.kind, this.text, {this.siteId});

  /// `site` | `today` | `wages` | `sup` | `lab`
  final String kind;
  final String text;
  final String? siteId;
}

class HomeData {
  const HomeData({
    required this.cur,
    required this.sup,
    required this.days30,
    required this.paid,
    required this.dueIds,
    required this.dueTotal,
    required this.slices,
    required this.sitesBy,
    required this.usual,
    required this.todayCount,
    required this.hasAny,
    required this.hasMoney,
    required this.insights,
  });
  final OverallFigures cur;
  final SuppliersDue sup;

  /// Labour cost + people present for each of the last 30 days (oldest first).
  /// The 7-day view uses `days30.sublist(23)`.
  final List<DayCost> days30;

  /// Wages paid in the range (payout money).
  final double paid;

  /// Employees with wages due.
  final List<String> dueIds;
  final double dueTotal;
  final List<CostSlice> slices;

  /// Top 5 sites by cost (cost > 0).
  final List<SiteFigures> sitesBy;

  /// Usual headcount (average of the 7 days before today with >0 present).
  final int usual;
  final int todayCount;
  final bool hasAny;
  final bool hasMoney;
  final List<HomeInsight> insights;
}

/// Home overview numbers. [range] = `month` | `all` (the `home` filter).
HomeData homeData(AppState state, {String range = 'month', String? today}) {
  final td = today ?? todayStr();
  final books = Books(state);
  const fAll = Filters();
  final fp = range == 'all' ? fAll : fAll.copyWith(period: 'month');
  final cur = overallFigures(state, books.calc, fp, range == 'all' ? DateRange.none : periodRange(fp, today: td), books.siteSet);
  final sup = suppliersDue(state);
  final list = <DayCost>[];
  final idx = <String, int>{};
  for (var i = 29; i >= 0; i--) {
    final d = addDays(td, -i);
    idx[d] = list.length;
    list.add(DayCost(d));
  }
  for (final r in state.attendance) {
    final i = idx[r.date];
    if (i != null) {
      list[i].cost += books.calc(r).total;
      list[i].count++;
    }
  }
  for (final p in state.payouts) {
    final i = p.bonus > 0 ? idx[p.createdAt] : null;
    if (i != null) list[i].cost += p.bonus;
  }
  for (final x in list) {
    x.cost = r2(x.cost);
  }
  final pr = range == 'all' ? DateRange.none : periodRange(fAll.copyWith(period: 'month'), today: td);
  final paid = r2(state.payouts.where((p) => pr.contains(p.createdAt)).fold<double>(0, (s, p) => s + payAmt(p)));
  final due = wagesDue(state);
  final dueIds = due.keys.where((id) => due[id]! > 0).toList();
  final dueTotal = r2(dueIds.fold<double>(0, (s, id) => s + due[id]!));
  final slices = costSlices(cur.labour, cur.byCat);
  final sitesBy = sortedStable(cur.rows.where((x) => x.cost > 0), (a, b) => cmpNum(b.cost, a.cost)).take(5).toList();
  var sum = 0, nd = 0;
  for (var i = 22; i < 29; i++) {
    if (list[i].count > 0) {
      sum += list[i].count;
      nd++;
    }
  }
  final usual = nd > 0 ? jsRound(sum / nd).toInt() : 0;
  final todayCount = list[29].count;
  final hasAny = state.sites.length + state.employees.length > 0;
  final hasMoney = cur.spent > 0 || list.any((x) => x.cost > 0);
  final ins = <HomeInsight>[];
  if (sitesBy.isNotEmpty) {
    ins.add(HomeInsight(
      'site',
      t(range == 'all' ? 'Most expensive site so far: {name} ({amt})' : 'Most expensive site this month: {name} ({amt})',
          {'name': sitesBy[0].site.name, 'amt': inr(sitesBy[0].cost)}),
      siteId: sitesBy[0].site.id,
    ));
  }
  if (todayCount > 0 && usual > 0) {
    ins.add(HomeInsight('today', t('{n} present today, usually about {m} a day', {'n': todayCount, 'm': usual})));
  } else if (todayCount == 0 && usual > 0 && state.employees.isNotEmpty) {
    ins.add(HomeInsight('today', t('Nobody marked today yet, usually about {m} a day', {'m': usual})));
  }
  if (dueTotal > 0) {
    ins.add(HomeInsight('wages',
        t(dueIds.length == 1 ? 'Wages due {amt} to 1 person' : 'Wages due {amt} to {n} people', {'amt': inr(dueTotal), 'n': dueIds.length})));
  }
  if (sup.total > 0 && sup.list.isNotEmpty) {
    ins.add(HomeInsight('sup', t('You owe shops {amt}, most of it to {name}', {'amt': inr(sup.total), 'name': sup.list[0].name})));
  }
  if (cur.spent > 0 && cur.labour > 0) {
    ins.add(HomeInsight('lab',
        t(range == 'all' ? 'Labour is {p}% of your total spending' : 'Labour is {p}% of your spending this month', {'p': pctOf(cur.labour, cur.spent)})));
  }
  return HomeData(
    cur: cur,
    sup: sup,
    days30: list,
    paid: paid,
    dueIds: dueIds,
    dueTotal: dueTotal,
    slices: slices,
    sitesBy: sitesBy,
    usual: usual,
    todayCount: todayCount,
    hasAny: hasAny,
    hasMoney: hasMoney,
    insights: ins.take(5).toList(),
  );
}

/// Bottom-nav counters (web `NavBar`): Attendance = active staff not marked
/// today (present or absent); Pay = people with wages due + shops with money due.
class NavBadges {
  const NavBadges({required this.unmarked, required this.payN, required this.peopleDue, required this.shopsDue});
  final int unmarked;
  final int payN;
  final int peopleDue;
  final int shopsDue;
}

NavBadges navBadges(AppState state, {String? today}) {
  final td = today ?? todayStr();
  final mark = <String>{};
  for (final r in state.attendance) {
    if (r.date == td) mark.add(r.employeeId);
  }
  for (final l in state.leaves) {
    if (l.date == td) mark.add(l.employeeId);
  }
  final unmarked = state.employees.fold<int>(0, (n, e) => (e.active && !mark.contains(e.id)) ? n + 1 : n);
  final supN = suppliersDue(state).list.length;
  final due = wagesDue(state);
  final people = due.values.fold<int>(0, (n, v) => v > 0 ? n + 1 : n);
  return NavBadges(unmarked: unmarked, payN: people + supN, peopleDue: people, shopsDue: supN);
}

/// Should the daily "mark today's attendance" popup show? (web `shouldPrompt`;
/// the caller checks `sitepay_prompt_date` separately.)
bool shouldPrompt(AppState state, {required bool seenToday, String? today}) {
  final td = today ?? todayStr();
  final act = state.employees.where((e) => e.active).toList();
  if (act.isEmpty || seenToday) return false;
  return !act.every((e) => state.attendance.any((r) => r.date == td && r.employeeId == e.id) || state.hasLeave(e.id, td));
}
