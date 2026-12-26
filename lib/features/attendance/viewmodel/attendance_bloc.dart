import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/attendance.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../domain/lists.dart';
import 'attendance_event.dart';
import 'attendance_ops.dart';
import 'attendance_state.dart';

export 'attendance_event.dart';
export 'attendance_ops.dart' show AttConfirm, ConfirmKind;
export 'attendance_state.dart';

/// View-model of the Attendance tab (Day + Calendar + History), the add-attendance sheet
/// and the cards inside them. All writes go through the repository use-cases;
/// every number shown comes from `lib/domain`.
class AttendanceBloc extends Bloc<AttendanceEvent, AttendanceState> {
  AttendanceBloc(this._repo, {String? date, String? siteId, bool calendar = false}) : _ops = AttendanceOps(_repo), super(_initial(_repo.state, date, siteId, calendar)) {
    _sub = _repo.stream.listen((s) => add(AttAppChanged(s)));
    on<AttAppChanged>((e, emit) => emit(_withApp(e.app)));
    on<AttSeeded>(_onSeeded);
    on<AttViewChanged>((e, emit) => emit(state.copyWith(view: switch (e.view) {
      'cal' => AttView.calendar,
      'hist' => AttView.history,
      _ => AttView.day,
    })));
    on<AttHistQueryChanged>((e, emit) => emit(state.copyWith(histQuery: e.q, histLimit: attHistoryPage)));
    on<AttHistMoreShown>((e, emit) => emit(state.copyWith(histLimit: state.histLimit + attHistoryPage)));
    on<AttDateChanged>((e, emit) {
      if (dateOk(e.date) && e.date != state.date) emit(state.copyWith(date: e.date, expanded: const {}, addingExtra: const {}));
    });
    on<AttDateStepped>((e, emit) => emit(state.copyWith(date: addDays(state.date, e.delta), expanded: const {}, addingExtra: const {})));
    on<AttTopSiteChanged>((e, emit) => emit(state.copyWith(topSite: e.siteId)));
    on<AttQueryChanged>((e, emit) => emit(state.copyWith(filters: state.filters.copyWith(q: e.q))));
    on<AttShowChanged>((e, emit) => emit(state.copyWith(filters: state.filters.copyWith(show: e.show))));
    on<AttSiteFilterChanged>((e, emit) => emit(state.copyWith(filters: state.filters.copyWith(siteIds: e.siteIds))));
    on<AttFiltersCleared>((e, emit) => emit(state.copyWith(filters: Filters.forKey('att'))));

    on<AttPresentTapped>((e, emit) {
      final c = _ops.tapPresent(empId: e.empId, date: e.date, siteId: _siteOrNull(state.effSite(e.empId, e.topSite)));
      emit(c == null ? _withApp(_repo.state) : state.copyWith(app: _repo.state, confirm: c));
    });
    on<AttAbsentTapped>((e, emit) {
      final c = _ops.tapAbsent(empId: e.empId, date: e.date, siteId: _siteOrNull(state.effSite(e.empId, e.topSite)));
      emit(c == null ? _withApp(_repo.state) : state.copyWith(app: _repo.state, confirm: c));
    });
    on<AttConfirmAccepted>((e, emit) {
      final c = state.confirm;
      if (c == null) return;
      _ops.apply(c);
      emit(_withApp(_repo.state, base: state.copyWith(clearConfirm: true)));
    });
    on<AttConfirmDismissed>((e, emit) => emit(state.copyWith(clearConfirm: true)));

    on<AttCardSiteChanged>((e, emit) {
      final rec = state.recFor(e.empId, e.date);
      if (rec != null) {
        _repo.setAttendanceSite(rec.id, e.siteId);
        emit(_withApp(_repo.state));
      } else {
        emit(state.copyWith(ownSites: {...state.ownSites, e.empId: OwnSite(e.siteId, e.topSite)}));
      }
    });
    on<AttExpandToggled>((e, emit) {
      final x = {...state.expanded};
      if (!x.remove(e.recId)) x.add(e.recId);
      emit(state.copyWith(expanded: x));
    });
    on<AttAllowanceToggled>((e, emit) {
      _repo.toggleAllowance(e.recId, e.allowanceId);
      emit(_withApp(_repo.state));
    });
    on<AttAllowanceAmountCommitted>((e, emit) {
      final rec = _rec(e.recId);
      final al = rec == null ? null : state.emp(rec.employeeId)?.allowance(e.allowanceId);
      if (rec == null || al == null) return;
      final n = clampAttInput(e.text, amount: true);
      if (n != (rec.allowanceAmounts[al.id] ?? al.amount)) _repo.setAllowanceAmount(rec.id, al, n);
      emit(_withApp(_repo.state));
    });
    on<AttOtModeChanged>((e, emit) {
      _repo.setOtMode(e.recId, e.mode);
      emit(_withApp(_repo.state));
    });
    on<AttOtCommitted>((e, emit) {
      final rec = _rec(e.recId);
      if (rec == null) return;
      final amt = rec.otMode == 'amount';
      final n = clampAttInput(e.text, amount: amt);
      if (n != (amt ? rec.otAmount : rec.otHours)) amt ? _repo.setOtAmount(rec.id, n) : _repo.setOtHours(rec.id, n);
      emit(_withApp(_repo.state));
    });
    on<AttExtraFormOpened>((e, emit) => emit(state.copyWith(addingExtra: {...state.addingExtra, e.recId: 'Food'})));
    on<AttExtraFormClosed>((e, emit) => emit(state.copyWith(addingExtra: {...state.addingExtra}..remove(e.recId))));
    on<AttExtraLabelChanged>((e, emit) {
      if (state.addingExtra.containsKey(e.recId)) emit(state.copyWith(addingExtra: {...state.addingExtra, e.recId: e.label}));
    });
    on<AttExtraSubmitted>((e, emit) {
      final label = state.addingExtra[e.recId] ?? 'Food';
      if (_repo.addExtraAllowance(e.recId, label, e.amountText)) {
        emit(_withApp(_repo.state, base: state.copyWith(addingExtra: {...state.addingExtra}..remove(e.recId))));
      }
    });
    on<AttExtraAmountCommitted>((e, emit) {
      final rec = _rec(e.recId);
      if (rec == null || e.index < 0 || e.index >= rec.extraAllowances.length) return;
      final n = clampAttInput(e.text, amount: true);
      if (n != rec.extraAllowances[e.index].amount) _repo.setExtraAllowanceAmount(rec.id, e.index, n);
      emit(_withApp(_repo.state));
    });
    on<AttExtraRemoved>((e, emit) {
      _repo.removeExtraAllowance(e.recId, e.index);
      emit(_withApp(_repo.state));
    });

    on<AttCalStepped>((e, emit) {
      final d = DateTime(state.calYear, state.calMonth + e.delta, 1);
      emit(state.copyWith(calYear: d.year, calMonth: d.month));
    });
    on<AttCalToday>((e, emit) {
      final d = AppClock.now();
      emit(state.copyWith(calYear: d.year, calMonth: d.month));
    });
    on<AttCalSitesChanged>((e, emit) => emit(state.copyWith(calFilters: state.calFilters.copyWith(siteIds: e.siteIds))));
    on<AttCalStaffChanged>((e, emit) => emit(state.copyWith(calFilters: state.calFilters.copyWith(empIds: e.empIds))));
    on<AttCalInactiveToggled>((e, emit) => emit(state.copyWith(calInactive: !state.calInactive)));
    on<AttCalFiltersCleared>((e, emit) => emit(state.copyWith(calFilters: Filters.forKey('cal'))));
  }

  final SitePayRepository _repo;
  final AttendanceOps _ops;
  late final StreamSubscription<AppState> _sub;

  static String? _siteOrNull(String s) => s.isEmpty ? null : s;

  static AttendanceState _initial(AppState app, String? date, String? siteId, bool calendar) {
    final d = (date != null && dateOk(date)) ? date : todayStr();
    final p = parseDate(d);
    return AttendanceState(
      app: app,
      view: calendar ? AttView.calendar : AttView.day,
      date: d,
      topSite: siteId ?? '',
      filters: Filters.forKey('att'),
      calFilters: Filters.forKey('cal'),
      calYear: p.year,
      calMonth: p.month,
    );
  }

  AttendanceRecord? _rec(String recId) {
    for (final r in _repo.state.attendance) {
      if (r.id == recId) return r;
    }
    return null;
  }

  /// New app state: records that turned Present open their details panel,
  /// records that went away close it (web `wasPresent` effect). Records
  /// already present when the screen was built stay collapsed.
  AttendanceState _withApp(AppState app, {AttendanceState? base}) {
    final b = base ?? state;
    final before = {for (final r in b.app.attendance) r.id};
    final now = {for (final r in app.attendance) r.id};
    final added = now.difference(before);
    final gone = before.difference(now);
    var expanded = b.expanded;
    var adding = b.addingExtra;
    if (added.isNotEmpty || gone.isNotEmpty) {
      expanded = {...expanded.difference(gone), ...added};
      adding = {
        for (final e in adding.entries)
          if (!gone.contains(e.key)) e.key: e.value,
      };
    }
    return b.copyWith(app: app, expanded: expanded, addingExtra: adding);
  }

  void _onSeeded(AttSeeded e, Emitter<AttendanceState> emit) {
    final d = (e.date != null && dateOk(e.date!)) ? e.date! : state.date;
    final p = parseDate(d);
    emit(
      state.copyWith(
        date: d,
        topSite: e.siteId ?? state.topSite,
        view: e.calendar ? AttView.calendar : AttView.day,
        calYear: e.calendar ? p.year : null,
        calMonth: e.calendar ? p.month : null,
        expanded: d == state.date ? null : const {},
      ),
    );
  }

  /// Day detail of the calendar sheet for [date] (uses the `cal` filter):
  /// attendance still to be paid, plus who was absent.
  DayDetailData dayDetailFor(String date) {
    final open = dayDetail(state.app, date, state.calFilters.copyWith(status: 'unpaid'));
    return DayDetailData(groups: open.groups, total: open.total, nWork: open.nWork, absent: dayDetail(state.app, date, state.calFilters).absent);
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
