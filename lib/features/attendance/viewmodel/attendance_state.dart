import 'package:equatable/equatable.dart';

import '../../../data/models/app_state.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/employee.dart';
import '../../../data/models/site.dart';
import '../../../domain/calc.dart';
import '../../../domain/filters.dart';
import '../../../domain/lists.dart';
import 'attendance_ops.dart';

/// A per-card site picked on a card that has no record yet. Only valid while
/// the "Site for new ticks" selector still shows [top] (web `own` state,
/// reset whenever the top selector changes).
class OwnSite extends Equatable {
  const OwnSite(this.site, this.top);
  final String site;
  final String top;
  @override
  List<Object?> get props => [site, top];
}

enum AttView { day, calendar, history }

/// Paid records shown at first and added by each "Show more".
const int attHistoryPage = 50;

class AttendanceState extends Equatable {
  AttendanceState({
    required this.app,
    required this.view,
    required this.date,
    required this.topSite,
    required this.filters,
    required this.calFilters,
    required this.calYear,
    required this.calMonth,
    this.expanded = const {},
    this.ownSites = const {},
    this.addingExtra = const {},
    this.confirm,
    this.calInactive = false,
    this.histQuery = '',
    this.histLimit = attHistoryPage,
  }) : books = Books(app),
       openSites = app.sites.where((s) => s.isOpen).toList(),
       day = attendanceDay(app, date, filters),
       calendar = calendarMonth(app, calFilters, calYear, calMonth);

  final AppState app;
  final AttView view;
  final String date;

  /// Raw "Site for new ticks" choice ('' = No site).
  final String topSite;

  /// `att` filter (site 'Marked at', search, Show).
  final Filters filters;

  /// `cal` filter (site, staff).
  final Filters calFilters;
  final int calYear;

  /// 1-12
  final int calMonth;

  /// Ids of records whose details panel is open.
  final Set<String> expanded;
  final Map<String, OwnSite> ownSites;

  /// recId → label chosen in the open "+ Add allowance" form.
  final Map<String, String> addingExtra;
  final AttConfirm? confirm;

  /// "Include inactive staff" in the calendar's staff picker.
  final bool calInactive;

  /// Name search and page size of the History view.
  final String histQuery;
  final int histLimit;

  // ---- derived (functions of the fields above; not part of equality) ------
  final Books books;
  final List<Site> openSites;

  /// Everything marked on the day / in the month, paid or not.
  final AttendanceDayView day;
  final CalendarMonthData calendar;

  /// What the Day and Calendar views show: attendance still to be paid.
  late final AttendanceDayView openDay = unpaidDay(app, day);
  late final CalendarMonthData openCalendar = calendarMonth(app, calFilters.copyWith(status: 'unpaid'), calYear, calMonth);

  /// What the History view shows: paid attendance, newest first.
  late final List<AttendanceRecord> history = paidAttendance(app, q: histQuery);

  /// Paid records on the open day (they are in History, not in the list).
  int get nPaidDay => day.recs.where((r) => r.isPaid).length;

  /// The selector value that is actually shown (a closed site falls back to
  /// "No site").
  String get siteEff => openSites.any((s) => s.id == topSite) ? topSite : '';

  AttendanceRecord? recFor(String empId, String date) => AttendanceOps.recFor(app, empId, date);
  bool leaveFor(String empId, String date) => recFor(empId, date) == null && app.hasLeave(empId, date);

  /// Site a new tick on this card would get: own pick (while valid) else the top selector.
  String effSite(String empId, String top) {
    final o = ownSites[empId];
    return (o != null && o.top == top) ? o.site : top;
  }

  CalcResult calc(AttendanceRecord r) => books.calc(r);
  Employee? emp(String id) => books.empMap[id];

  bool get filtersActive => filters.siteIds.isNotEmpty || filters.q.trim().isNotEmpty || filters.show != 'all';

  AttendanceState copyWith({
    AppState? app,
    AttView? view,
    String? date,
    String? topSite,
    Filters? filters,
    Filters? calFilters,
    int? calYear,
    int? calMonth,
    Set<String>? expanded,
    Map<String, OwnSite>? ownSites,
    Map<String, String>? addingExtra,
    AttConfirm? confirm,
    bool clearConfirm = false,
    bool? calInactive,
    String? histQuery,
    int? histLimit,
  }) => AttendanceState(
    app: app ?? this.app,
    view: view ?? this.view,
    date: date ?? this.date,
    topSite: topSite ?? this.topSite,
    filters: filters ?? this.filters,
    calFilters: calFilters ?? this.calFilters,
    calYear: calYear ?? this.calYear,
    calMonth: calMonth ?? this.calMonth,
    expanded: expanded ?? this.expanded,
    ownSites: ownSites ?? this.ownSites,
    addingExtra: addingExtra ?? this.addingExtra,
    confirm: clearConfirm ? null : (confirm ?? this.confirm),
    calInactive: calInactive ?? this.calInactive,
    histQuery: histQuery ?? this.histQuery,
    histLimit: histLimit ?? this.histLimit,
  );

  @override
  List<Object?> get props => [app, view, date, topSite, filters, calFilters, calYear, calMonth, expanded, ownSites, addingExtra, confirm, calInactive, histQuery, histLimit];
}
