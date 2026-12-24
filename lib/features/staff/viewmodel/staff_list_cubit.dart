import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_state.dart';
import '../../../data/models/employee.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../domain/lists.dart';
import '../../../domain/wages.dart';

/// One row of the Staff list (all numbers from the domain: same as Pay / Home).
class StaffRow extends Equatable {
  const StaffRow({
    required this.id,
    required this.name,
    required this.role,
    required this.phone,
    required this.active,
    required this.dailyWage,
    required this.unpaid,
    required this.balance,
  });

  final String id;
  final String name;
  final String role;
  final String phone;
  final bool active;
  final double dailyWage;

  /// Wages still to pay (`wagesDue`).
  final double unpaid;

  /// `>0` balance owed, `<0` advance given.
  final double balance;

  double get advance => balance < 0 ? -balance : 0;

  String get subtitle => [role, phone].where((s) => s.isNotEmpty).join(' · ');

  @override
  List<Object?> get props => [id, name, role, phone, active, dailyWage, unpaid, balance];
}

/// Everything the Staff tab shows.
class StaffListState extends Equatable {
  const StaffListState({
    required this.filters,
    required this.rows,
    required this.total,
    required this.active,
    required this.inactive,
    required this.today,
    required this.wages,
    required this.advance,
  });

  /// `show` (all|active|inactive), `q`, `hasUnpaid`, `sort` (name|unpaid).
  final Filters filters;
  final List<StaffRow> rows;
  final int total;
  final int active;
  final int inactive;

  /// Employees with attendance today.
  final int today;

  /// Total wages to pay (all staff, not filtered).
  final double wages;

  /// Total advance given.
  final double advance;

  bool get hasEmployees => total > 0;

  /// A search / status / unpaid filter hides some rows.
  bool get isFiltered => filters.show != 'all' || filters.q.trim().isNotEmpty || filters.hasUnpaid;

  @override
  List<Object?> get props => [filters, rows, total, active, inactive, today, wages, advance];
}

StaffListState buildStaffListState(AppState s, Filters f) {
  final d = staffList(s, f);
  final unpaid = wagesDue(s);
  final bals = balanceMap(s);
  return StaffListState(
    filters: f,
    rows: [
      for (final Employee e in d.list)
        StaffRow(id: e.id, name: e.name, role: e.role, phone: e.phone, active: e.active, dailyWage: e.dailyWage, unpaid: unpaid[e.id] ?? 0, balance: bals[e.id] ?? 0),
    ],
    total: s.employees.length,
    active: s.employees.length - d.nInactive,
    inactive: d.nInactive,
    today: d.today,
    wages: d.wages,
    advance: d.adv,
  );
}

/// View-model of the Staff tab: summary tiles + searchable / filterable list.
class StaffListCubit extends Cubit<StaffListState> {
  StaffListCubit(this._repo, {Filters? filters}) : super(buildStaffListState(_repo.state, filters ?? Filters.forKey('staff'))) {
    _sub = _repo.stream.listen((s) => emit(buildStaffListState(s, state.filters)));
  }

  final SitePayRepository _repo;
  late final StreamSubscription<AppState> _sub;

  void _set(Filters f) => emit(buildStaffListState(_repo.state, f));

  void setQuery(String q) => _set(state.filters.copyWith(q: q));

  /// `all` | `active` | `inactive`
  void setShow(String show) => _set(state.filters.copyWith(show: show));

  void toggleUnpaid() => _set(state.filters.copyWith(hasUnpaid: !state.filters.hasUnpaid));

  /// `name` | `unpaid`
  void setSort(String sort) => _set(state.filters.copyWith(sort: sort));

  /// "Clear filters": back to the defaults (the sort order stays).
  void clearFilters() => _set(Filters.forKey('staff').copyWith(sort: state.filters.sort));

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
