/// Derived data for the Attendance day view, Calendar, Sites list and Staff list.
library;

import '../core/utils/collections.dart';
import '../core/utils/dates.dart';
import '../core/utils/js_compat.dart';
import '../data/models/app_state.dart';
import '../data/models/attendance.dart';
import '../data/models/employee.dart';
import '../data/models/site.dart';
import 'calc.dart';
import 'filters.dart';
import 'wages.dart';

// ------------------------------------------------------- Attendance (day) ----

class AttendanceDayView {
  const AttendanceDayView({
    required this.date,
    required this.recs,
    required this.recByEmp,
    required this.leaveByEmp,
    required this.allEmps,
    required this.emps,
    required this.activeCount,
    required this.nAbsent,
    required this.nUnmarked,
    required this.dayTotal,
  });
  final String date;

  /// Present records of the day.
  final List<AttendanceRecord> recs;
  final Map<String, AttendanceRecord> recByEmp;
  final Map<String, Leave> leaveByEmp;

  /// Active employees + inactive ones that have a mark that day.
  final List<Employee> allEmps;

  /// After the screen filter (`att`: show/q/siteIds).
  final List<Employee> emps;
  final int activeCount;
  final int nAbsent;
  final int nUnmarked;
  final double dayTotal;
}

AttendanceDayView attendanceDay(AppState state, String date, Filters f) {
  final books = Books(state);
  final recs = state.attendance.where((r) => r.date == date).toList();
  final recByEmp = <String, AttendanceRecord>{for (final r in recs) r.employeeId: r};
  final leaveByEmp = <String, Leave>{for (final l in state.leaves) if (l.date == date) l.employeeId: l};
  final allEmps = state.employees.where((e) => e.active || recByEmp.containsKey(e.id) || leaveByEmp.containsKey(e.id)).toList();
  final q = jsTrim(f.q).toLowerCase();
  final emps = allEmps.where((e) {
    final rec = recByEmp[e.id];
    if (q.isNotEmpty && !e.name.toLowerCase().contains(q)) return false;
    if (f.show == 'present' && rec == null) return false;
    if (f.show == 'unmarked' && (rec != null || leaveByEmp.containsKey(e.id))) return false;
    if (f.show == 'absent' && (rec != null || !leaveByEmp.containsKey(e.id))) return false;
    if (f.siteIds.isNotEmpty && !(rec != null && siteOk(rec.siteId, f, books.siteSet))) return false;
    return true;
  }).toList();
  final nAbsent = allEmps.where((e) => !recByEmp.containsKey(e.id) && leaveByEmp.containsKey(e.id)).length;
  final nUnmarked = state.employees.where((e) => e.active && !recByEmp.containsKey(e.id) && !leaveByEmp.containsKey(e.id)).length;
  final dayTotal = r2(recs.fold<double>(0, (s, r) => s + books.calc(r).total));
  return AttendanceDayView(
    date: date,
    recs: recs,
    recByEmp: recByEmp,
    leaveByEmp: leaveByEmp,
    allEmps: allEmps,
    emps: emps,
    activeCount: state.employees.where((e) => e.active).length,
    nAbsent: nAbsent,
    nUnmarked: nUnmarked,
    dayTotal: dayTotal,
  );
}

/// [day] without its paid records and the people they belong to: what is still
/// open on the Attendance tab (paid days are listed by [paidAttendance]).
AttendanceDayView unpaidDay(AppState state, AttendanceDayView day) {
  final paidEmps = {for (final r in day.recs) if (r.isPaid) r.employeeId};
  if (paidEmps.isEmpty) return day;
  final books = Books(state);
  bool open(Employee e) => !paidEmps.contains(e.id);
  final recs = day.recs.where((r) => !r.isPaid).toList();
  return AttendanceDayView(
    date: day.date,
    recs: recs,
    recByEmp: {for (final r in recs) r.employeeId: r},
    leaveByEmp: day.leaveByEmp,
    allEmps: day.allEmps.where(open).toList(),
    emps: day.emps.where(open).toList(),
    activeCount: state.employees.where((e) => e.active && open(e)).length,
    nAbsent: day.nAbsent,
    nUnmarked: day.nUnmarked,
    dayTotal: r2(recs.fold<double>(0, (s, r) => s + books.calc(r).total)),
  );
}

/// Every paid record, newest day first, then by name. [q] searches the name.
List<AttendanceRecord> paidAttendance(AppState state, {String q = ''}) {
  final names = {for (final e in state.employees) e.id: e.name};
  final needle = jsTrim(q).toLowerCase();
  String name(AttendanceRecord r) => names[r.employeeId] ?? '';
  return sortedStable(state.attendance.where((r) => r.isPaid && (needle.isEmpty || name(r).toLowerCase().contains(needle))), (a, b) {
    final d = b.date.compareTo(a.date);
    return d != 0 ? d : jsLocaleCompare(name(a), name(b));
  });
}

// --------------------------------------------------------------- Calendar ----

/// Colours per site used by the calendar dots / legend (web `SITE_COLORS`).
const List<int> siteColors = [0xFF2563EB, 0xFF16A34A, 0xFFD97706, 0xFF9333EA, 0xFF0891B2, 0xFFDB2777, 0xFF65A30D, 0xFFDC2626];
const int noSiteColor = 0xFF9CA3AF;

class CalendarCell {
  const CalendarCell({required this.ds, required this.day, required this.inMonth, required this.n, required this.sites, this.nPaid = 0});
  final String ds;
  final int day;
  final bool inMonth;

  /// Workers present (filtered).
  final int n;

  /// How many of [n] are already paid.
  final int nPaid;

  /// Distinct site keys ('none' for no site) in order of appearance.
  final List<String> sites;
}

class CalendarMonthData {
  const CalendarMonthData({required this.cells, required this.n, required this.amt, required this.used, required this.colorOf});
  final List<CalendarCell> cells;

  /// Worker-days in the month.
  final int n;
  final double amt;

  /// Site keys used in the month (legend).
  final List<String> used;

  /// siteId (or 'none') -> colour.
  final Map<String, int> colorOf;
}

/// [f] is the `cal` filter (site/staff). [month] is 1-12.
CalendarMonthData calendarMonth(AppState state, Filters f, int year, int month) {
  final books = Books(state);
  final byDate = <String, List<AttendanceRecord>>{};
  for (final r in state.attendance) {
    if (!dateOk(r.date) || !recMatch(r, f, DateRange.none, books.siteSet)) continue;
    (byDate[r.date] ??= []).add(r);
  }
  final colorOf = <String, int>{'none': noSiteColor};
  for (var i = 0; i < state.sites.length; i++) {
    colorOf[state.sites[i].id] = siteColors[i % siteColors.length];
  }
  final first = DateTime(year, month, 1);
  final offset = first.weekday % 7;
  final dim = DateTime(year, month + 1, 0).day;
  final rows = ((offset + dim) / 7).ceil();
  final cells = <CalendarCell>[];
  for (var i = 0; i < rows * 7; i++) {
    final ds = dstr(DateTime(year, month, 1 - offset + i));
    final recs = byDate[ds] ?? const <AttendanceRecord>[];
    final sites = <String>[];
    for (final r in recs) {
      final k = recSite(r.siteId, books.siteSet);
      if (!sites.contains(k)) sites.add(k);
    }
    cells.add(CalendarCell(
      ds: ds,
      day: int.parse(ds.substring(8)),
      inMonth: ds.substring(0, 7) == '$year-${pad2(month)}',
      n: recs.length,
      nPaid: recs.where((r) => r.isPaid).length,
      sites: sites,
    ));
  }
  var n = 0;
  var amt = 0.0;
  final used = <String>[];
  for (var d = 1; d <= dim; d++) {
    final recs = byDate['$year-${pad2(month)}-${pad2(d)}'];
    if (recs == null) continue;
    n += recs.length;
    for (final r in recs) {
      amt += books.calc(r).total;
      final k = recSite(r.siteId, books.siteSet);
      if (!used.contains(k)) used.add(k);
    }
  }
  return CalendarMonthData(cells: cells, n: n, amt: r2(amt), used: used, colorOf: colorOf);
}

/// Day detail groups: records of [date] grouped by site key (web `DayDetail`).
class DayGroup {
  const DayGroup(this.siteKey, this.recs);
  final String siteKey;
  final List<AttendanceRecord> recs;
}

class DayDetailData {
  const DayDetailData({required this.groups, required this.total, required this.nWork, required this.absent});
  final List<DayGroup> groups;
  final double total;
  final int nWork;
  final List<Employee> absent;
}

DayDetailData dayDetail(AppState state, String date, Filters f) {
  final books = Books(state);
  final m = <String, List<AttendanceRecord>>{};
  for (final r in state.attendance) {
    if (r.date != date || !recMatch(r, f, DateRange.none, books.siteSet)) continue;
    (m[recSite(r.siteId, books.siteSet)] ??= []).add(r);
  }
  final groups = m.entries.map((e) => DayGroup(e.key, e.value)).toList();
  final total = r2(groups.fold<double>(0, (s, g) => s + g.recs.fold<double>(0, (q, r) => q + books.calc(r).total)));
  final nWork = groups.fold<int>(0, (s, g) => s + g.recs.length);
  final absent = (f.siteIds.isNotEmpty || f.status != 'all')
      ? <Employee>[]
      : [
          for (final l in state.leaves)
            if (l.date == date &&
                (f.empIds.isEmpty || f.empIds.contains(l.employeeId)) &&
                !state.attendance.any((r) => r.date == date && r.employeeId == l.employeeId) &&
                books.empMap[l.employeeId] != null)
              books.empMap[l.employeeId]!,
        ];
  return DayDetailData(groups: groups, total: total, nWork: nWork, absent: absent);
}

// -------------------------------------------------------------- Sites list ----

class SitesListData {
  const SitesListData({required this.shown, required this.received, required this.balance, required this.recover, required this.counts});
  final List<Site> shown;
  final double received;
  final double balance;
  final double recover;

  /// `all`, `active`, `onhold`, `completed`, `cancelled` counts.
  final Map<String, int> counts;
}

/// Sites tab list + totals. [f] is the `sites` filter (status/type/due/q).
SitesListData sitesList(AppState state, Filters f) {
  final byRec = <String, double>{};
  final byExtra = <String, double>{};
  final byBill = <String, double>{};
  for (final r in state.siteReceipts) {
    byRec[r.siteId] = (byRec[r.siteId] ?? 0) + num0(r.amount);
    if (r.isExtra) byExtra[r.siteId] = (byExtra[r.siteId] ?? 0) + num0(r.amount);
  }
  for (final e in state.expenses) {
    if (e.billable && e.siteId != null) byBill[e.siteId!] = (byBill[e.siteId!] ?? 0) + num0(e.amount);
  }
  final q = jsTrim(f.q).toLowerCase();
  double cbal(Site s) => (s.contractAmount ?? 0) - ((byRec[s.id] ?? 0) - (byExtra[s.id] ?? 0));
  final shown = state.sites.where((s) {
    if (f.status != 'all' && s.effectiveStatus != f.status) return false;
    if (q.isNotEmpty && !s.name.toLowerCase().contains(q)) return false;
    if (f.type != 'all' && s.type != f.type) return false;
    if (f.due && !(s.isContract && cbal(s) > 0)) return false;
    return true;
  }).toList();
  var received = 0.0, balance = 0.0, recover = 0.0;
  for (final s in shown) {
    received += byRec[s.id] ?? 0;
    if (s.isContract) balance += cbal(s);
    final v = (byBill[s.id] ?? 0) - (byExtra[s.id] ?? 0);
    recover += v > 0 ? v : 0;
  }
  final counts = <String, int>{'all': state.sites.length, for (final k in SiteStatus.all) k: 0};
  for (final s in state.sites) {
    counts[s.effectiveStatus] = counts[s.effectiveStatus]! + 1;
  }
  return SitesListData(shown: shown, received: r2(received), balance: r2(balance), recover: r2(recover), counts: counts);
}

// --------------------------------------------------------------- Staff list ----

class StaffListData {
  const StaffListData({required this.list, required this.wages, required this.adv, required this.today, required this.nInactive});
  final List<Employee> list;

  /// Total wages to pay (all staff).
  final double wages;

  /// Total advance given.
  final double adv;

  /// Present today.
  final int today;
  final int nInactive;
}

/// Staff tab list + summary. [f] is the `staff` filter (show: all|active|inactive, q, hasUnpaid, sort name|unpaid).
StaffListData staffList(AppState state, Filters f, {String? today}) {
  final unpaid = wagesDue(state);
  final bals = balanceMap(state);
  final q = jsTrim(f.q).toLowerCase();
  final out = state.employees.where((e) {
    if (f.show == 'active' && !e.active) return false;
    if (f.show == 'inactive' && e.active) return false;
    if (q.isNotEmpty && !e.name.toLowerCase().contains(q)) return false;
    if (f.hasUnpaid && !((unpaid[e.id] ?? 0) > 0)) return false;
    return true;
  }).toList();
  final sorted = sortedStable(out, (a, b) {
    final c = (b.active ? 1 : 0) - (a.active ? 1 : 0);
    if (c != 0) return c;
    if (f.sort == 'unpaid') {
      final d = (unpaid[b.id] ?? 0) - (unpaid[a.id] ?? 0);
      if (d != 0) return d < 0 ? -1 : 1;
    }
    return jsLocaleCompare(a.name, b.name);
  });
  var wages = 0.0, adv = 0.0;
  for (final e in state.employees) {
    wages += unpaid[e.id] ?? 0;
    if ((bals[e.id] ?? 0) < 0) adv += -bals[e.id]!;
  }
  final td = today ?? todayStr();
  final empIds = {for (final e in state.employees) e.id};
  final w = <String>{};
  for (final a in state.attendance) {
    if (a.date == td && empIds.contains(a.employeeId)) w.add(a.employeeId);
  }
  return StaffListData(list: sorted, wages: r2(wages), adv: r2(adv), today: w.length, nInactive: state.employees.where((e) => !e.active).length);
}
