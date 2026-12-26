/// Employee balances, wages due, payout groups (To-pay screen) and payout
/// creation / undo. Exact port of the web accounting.
library;

import '../core/l10n/l10n.dart';
import '../core/utils/collections.dart';
import '../core/utils/dates.dart';
import '../core/utils/ids.dart';
import '../core/utils/js_compat.dart';
import '../core/utils/number_format.dart';
import '../data/models/app_state.dart';
import '../data/models/attendance.dart';
import '../data/models/employee.dart';
import '../data/models/payout.dart';
import 'calc.dart';
import 'filters.dart';
import 'suppliers.dart';

/// Money actually handed over for a payout: wages (`amount`) + bonus.
double payAmt(Payout p) => num0(p.paidOut);

/// "Bonus ₹500 (Onam)" of a payout that has one.
String bonusText(Payout p) => '${t('Bonus {amt}', {'amt': inr(p.bonus)})}${p.bonusNote.isEmpty ? '' : ' (${p.bonusNote})'}';

/// What a payout was for: its period, days and bonus.
String payoutDetail(Payout p) => [
      if (!p.isBonusOnly) '${t('{from} – {to}', {'from': fmtDate(p.from), 'to': fmtDate(p.to)})} · ${dayText(p.days)}',
      if (p.bonus > 0) bonusText(p),
    ].join(' · ');

/// Payouts whose bonus is a labour cost matching the filters. A bonus counts on
/// the day it was given, at its own site ('none' = general), and is always paid.
Iterable<Payout> bonusesFor(AppState state, Filters f, DateRange r, Set<String> siteSet) => state.payouts.where((p) =>
    p.bonus > 0 &&
    r.contains(p.createdAt) &&
    siteOk(p.bonusSiteId, f, siteSet) &&
    (f.empIds.isEmpty || f.empIds.contains(p.employeeId)) &&
    f.status != 'unpaid');

/// web `payDelta`: total - amount (>0 still owed, <0 advance).
double payDelta(Payout p) => r2(p.total - p.amount);

/// Employee balance = sum of (total - amount) over the employee's payouts:
/// >0 still owed, <0 advance given. Derived, never stored (web `balanceMap`).
Map<String, double> balanceMap(AppState state) {
  final m = <String, double>{};
  for (final p in state.payouts) {
    m[p.employeeId] = r2((m[p.employeeId] ?? 0) + payDelta(p));
  }
  return m;
}

/// How much of a payout's money belongs to each of its records.
class PayShare {
  const PayShare({this.ratio, this.flat = 0, this.none = false});
  final double? ratio;
  final double flat;
  final bool none;
}

Map<String, PayShare> payInfo(AppState state) {
  final cnt = <String, int>{};
  for (final r in state.attendance) {
    if (r.payoutId != null) cnt[r.payoutId!] = (cnt[r.payoutId!] ?? 0) + 1;
  }
  final m = <String, PayShare>{};
  for (final p in state.payouts) {
    final a = p.amount;
    if (p.total > 0) {
      m[p.id] = PayShare(ratio: a / p.total);
    } else {
      final c = cnt[p.id] ?? 0;
      m[p.id] = PayShare(flat: a / (c > 1 ? c : 1), none: c == 0);
    }
  }
  return m;
}

/// Money actually paid for one record (partial / extra payments are spread
/// over the payout's records proportionally to their wages).
double paidOf(Map<String, PayShare> pinfo, AttendanceRecord rec, CalcResult a) {
  if (!rec.isPaid) return 0;
  final i = pinfo[rec.payoutId];
  if (i == null) return a.total;
  return i.ratio != null ? a.total * i.ratio! : i.flat;
}

/// Wages still to pay per employee id = unpaid days + balance (owed adds,
/// advance reduces), never below 0. Same rule as Pay / Home / badges.
Map<String, double> wagesDue(AppState state) {
  final books = Books(state);
  final bals = balanceMap(state);
  final m = <String, double>{};
  for (final r in state.attendance) {
    if (!r.isPaid && books.empMap.containsKey(r.employeeId)) {
      m[r.employeeId] = r2((m[r.employeeId] ?? 0) + books.calc(r).total);
    }
  }
  final ids = <String>{...m.keys, ...bals.keys};
  for (final id in ids) {
    if (books.empMap.containsKey(id)) {
      final v = r2((m[id] ?? 0) + (bals[id] ?? 0));
      m[id] = v > 0 ? v : 0;
    }
  }
  return m;
}

/// One employee's unpaid days gathered for payment (web "group" `g`).
class PayGroup {
  PayGroup(this.emp, String d)
      : from = d,
        to = d;

  final Employee emp;
  final List<AttendanceRecord> recs = [];
  double wages = 0;

  /// allowance label (translated) -> amount.
  final Map<String, double> allow = {};
  double allowTotal = 0;
  double ot = 0;
  double otHours = 0;
  double otFixed = 0;
  int nHrs = 0;
  int nAmt = 0;
  double total = 0;
  String from;
  String to;

  /// Previous balance (>0 owed, <0 advance).
  double bal = 0;

  /// total + bal (can be negative = advance left after these days).
  double due = 0;

  /// What can be paid: max(0, due).
  double get toPay => due > 0 ? due : 0;

  void add(AttendanceRecord rec, CalcResult a) {
    recs.add(rec);
    wages += a.wage;
    ot += a.ot;
    if (rec.otMode == 'amount') {
      nAmt++;
      otFixed += rec.otAmount;
    } else {
      nHrs++;
      otHours += rec.otHours;
    }
    for (final x in a.allow) {
      allow[x.label] = r2((allow[x.label] ?? 0) + x.amount);
      allowTotal += x.amount;
    }
  }

  void finish(double balance) {
    bal = balance;
    wages = r2(wages);
    ot = r2(ot);
    allowTotal = r2(allowTotal);
    otHours = r2(otHours);
    otFixed = r2(otFixed);
    total = r2(wages + allowTotal + ot);
    due = r2(total + bal);
  }
}

/// All unpaid days of one employee as a group (Home "Pay employee" sheet).
PayGroup allUnpaidGroup(AppState state, Employee emp, {String? today}) {
  final books = Books(state);
  final td = today ?? todayStr();
  final g = PayGroup(emp, td);
  for (final rec in state.attendance) {
    if (rec.isPaid || rec.employeeId != emp.id) continue;
    final a = books.calc(rec);
    if (g.recs.isEmpty || rec.date.compareTo(g.from) < 0) g.from = rec.date;
    if (g.recs.isEmpty || rec.date.compareTo(g.to) > 0) g.to = rec.date;
    g.add(rec, a);
  }
  g.finish(balanceMap(state)[emp.id] ?? 0);
  return g;
}

/// A staff member with nothing unpaid in the period but money paid in it.
class PaidOnly {
  const PaidOnly(this.emp, this.amt);
  final Employee emp;
  final double amt;
}

/// Everything the "To pay" screen shows (web `ToPay` memo + derived numbers).
class ToPayView {
  const ToPayView({
    required this.groups,
    required this.dueList,
    required this.doneList,
    required this.unpaidAll,
    required this.paidBy,
    required this.paidOnly,
    required this.grand,
    required this.advTotal,
    required this.advN,
    required this.anyUnpaid,
    required this.nDone,
    required this.supDue,
    required this.supAdv,
    required this.supTotal,
    required this.supHidden,
    required this.both,
  });
  final List<PayGroup> groups;

  /// Groups with due > 0 (sorted per [toPayView] `sortByDue`).
  final List<PayGroup> dueList;

  /// Groups with due <= 0 (by name).
  final List<PayGroup> doneList;

  /// employeeId -> number of unpaid days (all periods).
  final Map<String, int> unpaidAll;

  /// employeeId -> money paid in the period.
  final Map<String, double> paidBy;
  final List<PaidOnly> paidOnly;

  /// Sum of max(0, due) over groups.
  final double grand;
  final double advTotal;
  final int advN;
  final bool anyUnpaid;
  final int nDone;
  final List<SupplierRow> supDue;
  final List<SupplierRow> supAdv;
  final double supTotal;
  final bool supHidden;

  /// "Both together": grand + supTotal when both > 0 else null.
  final double? both;
}

/// does a wage payout belong to the chosen sites? (web `payoutSiteOk`)
bool payoutSiteOk(Payout p, Filters f, Set<String> siteSet, Map<String, List<AttendanceRecord>> byPayout) {
  if (f.siteIds.isEmpty) return true;
  if (p.bonus > 0 && siteOk(p.bonusSiteId, f, siteSet)) return true;
  final recs = byPayout[p.id];
  return (recs != null && recs.isNotEmpty)
      ? recs.any((x) => siteOk(x.siteId, f, siteSet))
      : p.siteIds.any((id) => f.siteIds.contains(id));
}

Map<String, List<AttendanceRecord>> payoutsBySite(AppState state, Filters f) {
  final m = <String, List<AttendanceRecord>>{};
  if (f.siteIds.isNotEmpty) {
    for (final x in state.attendance) {
      if (x.payoutId != null) (m[x.payoutId!] ??= []).add(x);
    }
  }
  return m;
}

/// The To-pay screen (web `ToPay`). [f] is the `pay` filter
/// (`Filters.forKey('pay')`); [sortByDue] true = "Most due first".
ToPayView toPayView(AppState state, Filters f, {bool sortByDue = true, String? today}) {
  final books = Books(state);
  final bals = balanceMap(state);
  final ff = f.copyWith(status: 'unpaid');
  final r = periodRange(ff, today: today);
  final siteSet = books.siteSet;
  final q = jsTrim(f.q).toLowerCase();
  final td = today ?? todayStr();
  final m = <String, PayGroup>{};
  final all = <String, int>{};
  for (final rec in state.attendance) {
    if (rec.isPaid) continue;
    final emp = books.empMap[rec.employeeId];
    if (emp == null) continue;
    all[emp.id] = (all[emp.id] ?? 0) + 1;
    if (q.isNotEmpty && !emp.name.toLowerCase().contains(q)) continue;
    if (!recMatch(rec, ff, r, siteSet)) continue;
    final g = m.putIfAbsent(emp.id, () => PayGroup(emp, rec.date));
    final a = books.calc(rec);
    g.add(rec, a);
    if (rec.date.compareTo(g.from) < 0) g.from = rec.date;
    if (rec.date.compareTo(g.to) > 0) g.to = rec.date;
  }
  // staff who are only owed an old balance (no unpaid days) still show
  if (f.siteIds.isEmpty) {
    for (final id in bals.keys) {
      final emp = books.empMap[id];
      if (emp == null || m.containsKey(id) || !(bals[id]! > 0)) continue;
      if (q.isNotEmpty && !emp.name.toLowerCase().contains(q)) continue;
      if (f.empIds.isNotEmpty && !f.empIds.contains(id)) continue;
      m[id] = PayGroup(emp, td);
      all[id] = all[id] ?? 0;
    }
  }
  final groups = m.values.toList();
  for (final g in groups) {
    var b = bals[g.emp.id] ?? 0;
    if (g.recs.isEmpty && !(b > 0)) b = 0;
    g.finish(b);
  }
  // money already paid inside the chosen period, per employee
  final pr = periodRange(f, today: today);
  final byPayout = payoutsBySite(state, f);
  final paidBy = <String, double>{};
  for (final p in state.payouts) {
    if (pr.hasFrom && p.createdAt.compareTo(pr.from!) < 0) continue;
    if (pr.hasTo && p.createdAt.compareTo(pr.to!) > 0) continue;
    if (!payoutSiteOk(p, f, siteSet, byPayout)) continue;
    paidBy[p.employeeId] = r2((paidBy[p.employeeId] ?? 0) + payAmt(p));
  }
  final paidOnly = sortedStable(
    paidBy.keys.where((id) {
      final emp = books.empMap[id];
      if (emp == null || m.containsKey(id)) return false;
      if (q.isNotEmpty && !emp.name.toLowerCase().contains(q)) return false;
      if (f.empIds.isNotEmpty && !f.empIds.contains(id)) return false;
      return true;
    }).map((id) => PaidOnly(books.empMap[id]!, paidBy[id]!)),
    (a, b) => jsLocaleCompare(a.emp.name, b.emp.name),
  );
  int byName(PayGroup a, PayGroup b) => jsLocaleCompare(a.emp.name, b.emp.name);
  final dueList = sortedStable(groups.where((g) => g.due > 0), sortByDue
      ? (PayGroup a, PayGroup b) {
          final d = b.due - a.due;
          return d != 0 ? (d < 0 ? -1 : 1) : byName(a, b);
        }
      : byName);
  final doneList = sortedStable(groups.where((g) => g.due <= 0), byName);
  final grand = r2(groups.fold<double>(0, (s, g) => s + g.toPay));
  var advSum = 0.0;
  var advN = 0;
  for (final id in bals.keys) {
    if (books.empMap.containsKey(id) && bals[id]! < 0) {
      advSum -= bals[id]!;
      advN++;
    }
  }
  final anyUnpaid = all.isNotEmpty ||
      bals.keys.any((id) => books.empMap.containsKey(id) && bals[id]! > 0) ||
      paidBy.isNotEmpty;
  // suppliers: all time; only the search box filters them
  final supHidden = f.empIds.isNotEmpty;
  final supAll = suppliersDue(state);
  bool supMatch(SupplierRow x) => q.isEmpty || x.name.toLowerCase().contains(q);
  final supDue = supHidden ? <SupplierRow>[] : supAll.list.where(supMatch).toList();
  final supAdv = supHidden
      ? <SupplierRow>[]
      : sortedStable(supAll.all.where((x) => x.advance > 0 && supMatch(x)), (a, b) {
          final d = b.advance - a.advance;
          return d != 0 ? (d < 0 ? -1 : 1) : jsLocaleCompare(a.name, b.name);
        });
  final supTotal = r2(supDue.fold<double>(0, (s, x) => s + x.still));
  return ToPayView(
    groups: groups,
    dueList: dueList,
    doneList: doneList,
    unpaidAll: all,
    paidBy: paidBy,
    paidOnly: paidOnly,
    grand: grand,
    advTotal: r2(advSum),
    advN: advN,
    anyUnpaid: anyUnpaid,
    nDone: doneList.length + paidOnly.length,
    supDue: supDue,
    supAdv: supAdv,
    supTotal: supTotal,
    supHidden: supHidden,
    both: (!supHidden && supTotal > 0 && grand > 0) ? r2(grand + supTotal) : null,
  );
}

/// Pay-dialog helpers -------------------------------------------------------

/// Result of validating the "Amount paying now" input (web `PayDialog.ok`).
bool payAmountOk(PayGroup g, double v) => v.isFinite && (v > 0 || (g.toPay == 0 && v == 0 && g.recs.isNotEmpty));

bool bonusOk(double v) => v.isFinite && v >= 0 && v <= 1e9;

/// No wages are paid, only a bonus: the days of [g] stay unpaid.
bool isBonusOnlyPay(PayGroup g, double paid, double bonus) => paid == 0 && bonus > 0 && !payAmountOk(g, paid);

/// Create the payout for [g] paying [paid] now, freezing the records' wage /
/// OT rate / allowance amounts (web `PayDialog.markPaid`). Returns the new
/// state, or the same state when the employee no longer exists. [bonus] is
/// stored beside the wages and changes neither `due` nor `carry`.
AppState applyPayout(
  AppState s,
  PayGroup g,
  double paid, {
  required List<String> siteIds,
  required String note,
  String? payoutId,
  String? today,
  double bonus = 0,
  String bonusNote = '',
  String? bonusSiteId,
}) {
  final pid = payoutId ?? Ids.next();
  final only = isBonusOnlyPay(g, paid, bonus);
  final recs = only ? const <AttendanceRecord>[] : g.recs;
  final ids = recs.map((r) => r.id).toSet();
  final emp = s.employeeById(g.emp.id);
  if (emp == null) return s;
  final attendance = s.attendance.map((r) {
    if (!ids.contains(r.id)) return r;
    final am = <String, double>{};
    for (final id in r.allowanceIds) {
      final d = emp.allowance(id);
      if (d != null) am[id] = r.allowanceAmounts[id] ?? d.amount;
    }
    return r.copyWith(
      payoutId: pid,
      wage: emp.dailyWage,
      otRateUsed: emp.effOt,
      otAmountPaid: recordOt(r, emp),
      allowanceAmts: am,
    );
  }).toList();
  final prev = balanceMap(s)[emp.id] ?? 0;
  final due = only ? 0.0 : r2(g.total + prev);
  final td = today ?? todayStr();
  final payout = Payout(
    id: pid,
    employeeId: emp.id,
    from: recs.isNotEmpty ? g.from : td,
    to: recs.isNotEmpty ? g.to : td,
    createdAt: td,
    siteIds: only ? const [] : List<String>.of(siteIds),
    filterNote: only ? '' : note,
    attendanceIds: recs.map((r) => r.id).toList(),
    days: recs.length,
    wages: only ? 0 : g.wages,
    allowances: only ? 0 : g.allowTotal,
    ot: only ? 0 : g.ot,
    total: only ? 0 : g.total,
    due: due,
    amount: paid,
    carry: r2(due - paid),
    bonus: bonus,
    bonusNote: bonus > 0 ? bonusNote : '',
    bonusSiteId: bonus > 0 ? bonusSiteId : null,
  );
  return s.copyWith(attendance: attendance, payouts: [...s.payouts, payout]);
}

/// Undo one payment: its days become unpaid again (web `undoPayout`).
AppState applyUndoPayout(AppState s, String payoutId) => s.copyWith(
      payouts: s.payouts.where((x) => x.id != payoutId).toList(),
      attendance: s.attendance
          .map((r) => r.payoutId == payoutId
              ? r.copyWith(payoutId: null, wage: null, otRateUsed: null, otAmountPaid: null, allowanceAmts: <String, double>{})
              : r)
          .toList(),
    );

/// "1 day" / "{n} days" (web `dayText`).
String dayText(int n) => n == 1 ? t('1 day') : t('{n} days', {'n': n});

/// Balance text (web `balText`).
String balText(double b) => b > 0 ? t('Balance owed {amt}', {'amt': inr(b)}) : t('Advance {amt}', {'amt': inr(-b)});

