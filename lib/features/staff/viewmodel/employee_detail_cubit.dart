import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_state.dart';
import '../../../data/models/employee.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import 'employee_report.dart';

/// The four sections of the employee page (`?tab=`).
enum EmployeeTab {
  overview,
  attendance,
  payments,
  report;

  static EmployeeTab parse(String? s) => EmployeeTab.values.firstWhere((t) => t.name == s, orElse: () => EmployeeTab.overview);
}

/// Period choices of the employee page (web `periodRange` keys).
const List<String> employeePeriods = ['all', 'today', 'week', 'lastweek', 'month', 'lastmonth', 'custom'];

const int _pageSize = 30;

class EmployeeDetailState extends Equatable {
  const EmployeeDetailState({required this.rev, required this.id, required this.filters, required this.limit, required this.data, required this.nAtt, required this.nPay});

  /// Bumped on every data change (the domain report is not Equatable).
  final int rev;
  final String id;
  final Filters filters;

  /// Rows shown in the attendance history / absent list ("Show more" adds 30).
  final int limit;

  /// `null` when the employee does not exist (any more).
  final EmployeeReportData? data;

  /// All attendance records / payments of this employee (for the delete text).
  final int nAtt;
  final int nPay;

  Employee? get employee => data?.employee;
  bool get periodIsAll => filters.period == 'all';

  @override
  List<Object?> get props => [rev, id, filters, limit, nAtt, nPay, data?.employee];
}

/// View-model of the employee page. The selected tab lives in the URL
/// (`/staff/:id?tab=`), the period / "show more" here (they stay when the tab changes).
class EmployeeDetailCubit extends Cubit<EmployeeDetailState> {
  EmployeeDetailCubit(this._repo, String id, {Filters? filters}) : super(_build(_repo.state, id, filters ?? Filters.forKey('empd'), _pageSize, 0)) {
    _sub = _repo.stream.listen((s) => emit(_build(s, state.id, state.filters, state.limit, state.rev + 1)));
  }

  final SitePayRepository _repo;
  late final StreamSubscription<AppState> _sub;

  static EmployeeDetailState _build(AppState s, String id, Filters f, int limit, int rev) {
    final e = s.employeeById(id);
    return EmployeeDetailState(
      rev: rev,
      id: id,
      filters: f,
      limit: limit,
      data: e == null ? null : EmployeeReportData.of(s, e, f),
      nAtt: s.attendance.where((a) => a.employeeId == id).length,
      nPay: s.payouts.where((p) => p.employeeId == id).length,
    );
  }

  void _set(Filters f, {int? limit}) => emit(_build(_repo.state, state.id, f, limit ?? state.limit, state.rev + 1));

  /// One of [employeePeriods] except `custom` (use [setCustomRange]).
  void setPeriod(String period) => _set(
    state.filters.copyWith(period: period, from: '', to: ''),
    limit: _pageSize,
  );

  /// Applies a custom range only when both dates are set and `from <= to`;
  /// returns whether it was applied.
  bool setCustomRange(String from, String to) {
    final ok = from.isNotEmpty && to.isNotEmpty && from.compareTo(to) <= 0;
    if (ok) {
      _set(
        state.filters.copyWith(period: 'custom', from: from, to: to),
        limit: _pageSize,
      );
    }
    return ok;
  }

  void showMore() => _set(state.filters, limit: state.limit + _pageSize);

  /// Make inactive (sets "left on" to today when empty).
  void makeInactive() => _repo.setEmployeeActive(state.id, false);

  /// Make active again (clears "left on" and the note).
  void makeActive() => _repo.setEmployeeActive(state.id, true);

  /// Deletes the employee with all attendance, absences and payments.
  void delete() => _repo.deleteEmployee(state.id);

  /// Removes one payment: its days become unpaid again.
  void undoPayout(String payoutId) => _repo.undoPayout(payoutId);

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
