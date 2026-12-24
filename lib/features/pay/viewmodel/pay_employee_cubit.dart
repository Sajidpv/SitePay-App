import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/collections.dart';
import '../../../core/utils/js_compat.dart';
import '../../../data/models/app_state.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/wages.dart';
import 'filter_cubit.dart';
import 'to_pay_cubit.dart';

enum PayEmployeeStep { pick, pay }

class PayEmployeeState extends Equatable {
  const PayEmployeeState({required this.rev, required this.employees, required this.selectedId, required this.step, this.group, this.owed = 0, this.advance = 0});
  final int rev;

  /// Active first, then by name (web `PayEmpSheet`).
  final List<StaffOption> employees;
  final String selectedId;
  final PayEmployeeStep step;

  /// All unpaid days of the chosen employee (null until chosen).
  final PayGroup? group;

  /// Still to pay (wages due incl. old balance).
  final double owed;

  /// Advance already given.
  final double advance;

  bool get hasEmployees => employees.isNotEmpty;
  bool get selected => group != null;

  PayEmployeeState copyWith({int? rev, String? selectedId, PayEmployeeStep? step, Object? group = _keep, double? owed, double? advance}) => PayEmployeeState(
    rev: rev ?? this.rev,
    employees: employees,
    selectedId: selectedId ?? this.selectedId,
    step: step ?? this.step,
    group: identical(group, _keep) ? this.group : group as PayGroup?,
    owed: owed ?? this.owed,
    advance: advance ?? this.advance,
  );

  @override
  List<Object?> get props => [rev, employees, selectedId, step, owed, advance];
}

const Object _keep = Object();

/// `/add/pay-employee`: pick any employee, see what is due, then pay with the
/// same dialog rules as the Pay tab.
class PayEmployeeCubit extends Cubit<PayEmployeeState> {
  PayEmployeeCubit(this._repo, {String? initialId}) : super(_make(_repo.state, initialId ?? '', 0)) {
    _sub = _repo.stream.listen((s) {
      if (state.step == PayEmployeeStep.pick) emit(_make(s, state.selectedId, state.rev + 1));
    });
  }

  final SitePayRepository _repo;
  late final StreamSubscription<AppState> _sub;

  static PayEmployeeState _make(AppState s, String id, int rev) {
    final emps = sortedStable(s.employees, (a, b) {
      final c = (b.active ? 1 : 0) - (a.active ? 1 : 0);
      return c != 0 ? c : jsLocaleCompare(a.name, b.name);
    });
    final emp = s.employeeById(id);
    PayGroup? g;
    var owed = 0.0, adv = 0.0;
    if (emp != null) {
      g = allUnpaidGroup(s, emp);
      owed = wagesDue(s)[emp.id] ?? 0;
      final b = balanceMap(s)[emp.id] ?? 0;
      adv = b < 0 ? -b : 0;
    }
    return PayEmployeeState(
      rev: rev,
      employees: [for (final e in emps) StaffOption(e.id, e.name, e.active)],
      selectedId: emp != null ? id : '',
      step: PayEmployeeStep.pick,
      group: g,
      owed: owed,
      advance: adv,
    );
  }

  void select(String id) => emit(_make(_repo.state, id, state.rev + 1));

  /// Next: the amount form for the chosen employee.
  void next() {
    if (state.group == null) return;
    emit(state.copyWith(step: PayEmployeeStep.pay));
  }

  void back() => emit(state.copyWith(step: PayEmployeeStep.pick));

  PayTarget? get target => state.group == null ? null : PayTarget(group: state.group!, note: t('All unpaid days'), other: 0, siteIds: const []);

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
