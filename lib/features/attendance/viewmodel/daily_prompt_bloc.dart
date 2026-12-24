import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/employee.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/home.dart';
import 'attendance_ops.dart';

sealed class DailyPromptEvent extends Equatable {
  const DailyPromptEvent();
  @override
  List<Object?> get props => const [];
}

class PromptAppChanged extends DailyPromptEvent {
  const PromptAppChanged(this.app);
  final AppState app;
  @override
  List<Object?> get props => [app];
}

class PromptSiteChanged extends DailyPromptEvent {
  const PromptSiteChanged(this.siteId);
  final String siteId;
  @override
  List<Object?> get props => [siteId];
}

class PromptPresentTapped extends DailyPromptEvent {
  const PromptPresentTapped(this.empId);
  final String empId;
  @override
  List<Object?> get props => [empId];
}

class PromptAbsentTapped extends DailyPromptEvent {
  const PromptAbsentTapped(this.empId);
  final String empId;
  @override
  List<Object?> get props => [empId];
}

class PromptConfirmAccepted extends DailyPromptEvent {
  const PromptConfirmAccepted();
}

class PromptConfirmDismissed extends DailyPromptEvent {
  const PromptConfirmDismissed();
}

class DailyPromptState extends Equatable {
  const DailyPromptState({required this.app, required this.today, this.sel = '', this.confirm});
  final AppState app;
  final String today;

  /// Raw selector value ('' = No site).
  final String sel;
  final AttConfirm? confirm;

  List<Site> get openSites => app.sites.where((s) => s.isOpen).toList();
  bool get hasSites => app.sites.isNotEmpty;

  /// Selector value actually shown (closed / deleted site => No site).
  String get siteId => openSites.any((s) => s.id == sel) ? sel : '';
  List<Employee> get emps => app.employees.where((e) => e.active).toList();
  AttendanceRecord? rec(String empId) => AttendanceOps.recFor(app, empId, today);
  bool leave(String empId) => rec(empId) == null && app.hasLeave(empId, today);
  int get present => emps.where((e) => rec(e.id) != null).length;
  int get absent => emps.where((e) => leave(e.id)).length;
  String siteName(String id) => app.siteById(id)?.name ?? '';

  DailyPromptState copyWith({AppState? app, String? sel, AttConfirm? confirm, bool clearConfirm = false}) =>
      DailyPromptState(app: app ?? this.app, today: today, sel: sel ?? this.sel, confirm: clearConfirm ? null : (confirm ?? this.confirm));

  @override
  List<Object?> get props => [app, today, sel, confirm];
}

/// "Today's attendance" sheet: tick / cross every active employee for today.
class DailyPromptBloc extends Bloc<DailyPromptEvent, DailyPromptState> {
  DailyPromptBloc(this._repo) : _ops = AttendanceOps(_repo), super(DailyPromptState(app: _repo.state, today: todayStr())) {
    _sub = _repo.stream.listen((s) => add(PromptAppChanged(s)));
    on<PromptAppChanged>((e, emit) => emit(state.copyWith(app: e.app)));
    on<PromptSiteChanged>((e, emit) => emit(state.copyWith(sel: e.siteId)));
    on<PromptPresentTapped>((e, emit) {
      final c = _ops.tapPresent(empId: e.empId, date: state.today, siteId: _site());
      emit(c == null ? state.copyWith(app: _repo.state) : state.copyWith(app: _repo.state, confirm: c));
    });
    on<PromptAbsentTapped>((e, emit) {
      final c = _ops.tapAbsent(empId: e.empId, date: state.today, siteId: _site());
      emit(c == null ? state.copyWith(app: _repo.state) : state.copyWith(app: _repo.state, confirm: c));
    });
    on<PromptConfirmAccepted>((e, emit) {
      final c = state.confirm;
      if (c == null) return;
      _ops.apply(c);
      emit(state.copyWith(app: _repo.state, clearConfirm: true));
    });
    on<PromptConfirmDismissed>((e, emit) => emit(state.copyWith(clearConfirm: true)));
  }

  final SitePayRepository _repo;
  final AttendanceOps _ops;
  late final StreamSubscription<AppState> _sub;

  String? _site() => state.siteId.isEmpty ? null : state.siteId;

  /// Should the sheet open? (domain `shouldPrompt` + the "seen today" flag).
  static bool shouldShow(SitePayRepository repo) => shouldPrompt(repo.state, seenToday: repo.promptSeenToday);

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
