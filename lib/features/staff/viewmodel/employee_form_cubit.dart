import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/js_compat.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/utils/result.dart';
import '../../../data/models/employee.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/calc.dart';
import '../../../domain/inputs.dart';

/// One allowance row of the form (typed text, validated by `checkEmployee`).
class AllowanceDraft extends Equatable {
  const AllowanceDraft({required this.id, required this.label, required this.amount});
  final String id;
  final String label;
  final String amount;
  AllowanceDraft copyWith({String? label, String? amount}) => AllowanceDraft(id: id, label: label ?? this.label, amount: amount ?? this.amount);
  @override
  List<Object?> get props => [id, label, amount];
}

/// Which field a validation message belongs to (to show it under that field).
enum EmpField { name, wage, ot, allowances, other }

/// A question to ask the user before the form is saved.
enum FormConfirm { duplicateName, makeInactive, reactivate }

class FormPlan extends Equatable {
  const FormPlan(this.confirms, {this.unpaid = 0});
  final List<FormConfirm> confirms;

  /// Unpaid wages of the employee (for the "make inactive" text).
  final double unpaid;
  @override
  List<Object?> get props => [confirms, unpaid];
}

class EmployeeFormState extends Equatable {
  const EmployeeFormState({
    this.editingId,
    this.name = '',
    this.role = '',
    this.phone = '',
    this.wage = '',
    this.ot = '',
    this.allowances = const [],
    this.active = true,
    this.leftOn = '',
    this.leftNote = '',
    this.error,
    this.errorVars,
    this.errorField = EmpField.other,
  });

  /// `null` = adding a new employee.
  final String? editingId;
  final String name, role, phone, wage, ot;
  final List<AllowanceDraft> allowances;
  final bool active;
  final String leftOn;
  final String leftNote;

  /// English message key (translate with `context.t(error, errorVars)`).
  final String? error;
  final Map<String, Object?>? errorVars;
  final EmpField errorField;

  bool get isEdit => editingId != null;
  bool hasAllowance(String label) => allowances.any((a) => a.label.trim().toLowerCase() == label.toLowerCase());

  /// Placeholder of the OT field: wage / 8 once a wage is typed.
  String get otHint {
    final w = parseNum(wage);
    return w > 0 ? jsString(r2(w / 8)) : t('wage / 8');
  }

  EmployeeFormState copyWith({
    String? name,
    String? role,
    String? phone,
    String? wage,
    String? ot,
    List<AllowanceDraft>? allowances,
    bool? active,
    String? leftOn,
    String? leftNote,
    bool clearError = false,
  }) => EmployeeFormState(
    editingId: editingId,
    name: name ?? this.name,
    role: role ?? this.role,
    phone: phone ?? this.phone,
    wage: wage ?? this.wage,
    ot: ot ?? this.ot,
    allowances: allowances ?? this.allowances,
    active: active ?? this.active,
    leftOn: leftOn ?? this.leftOn,
    leftNote: leftNote ?? this.leftNote,
    error: clearError ? null : error,
    errorVars: clearError ? null : errorVars,
    errorField: clearError ? EmpField.other : errorField,
  );

  EmployeeFormState withError(String key, Map<String, Object?>? vars, EmpField field) => EmployeeFormState(
    editingId: editingId,
    name: name,
    role: role,
    phone: phone,
    wage: wage,
    ot: ot,
    allowances: allowances,
    active: active,
    leftOn: leftOn,
    leftNote: leftNote,
    error: key,
    errorVars: vars,
    errorField: field,
  );

  @override
  List<Object?> get props => [editingId, name, role, phone, wage, ot, allowances, active, leftOn, leftNote, error, errorVars, errorField];
}

/// Add / edit employee form (web `EmployeeForm`). Validation = the shared
/// `checkEmployee` (same messages), writes = repository use-cases.
///
/// Flow: `prepare()` validates and returns the confirmations to ask (same
/// name / make inactive / reactivate), then `commit()` saves.
class EmployeeFormCubit extends Cubit<EmployeeFormState> {
  EmployeeFormCubit(this._repo, {String? employeeId}) : _original = employeeId == null ? null : _repo.state.employeeById(employeeId), super(_initial(_repo, employeeId));

  final SitePayRepository _repo;
  final Employee? _original;

  static EmployeeFormState _initial(SitePayRepository repo, String? id) {
    final e = id == null ? null : repo.state.employeeById(id);
    if (e == null) return EmployeeFormState(editingId: id);
    return EmployeeFormState(
      editingId: e.id,
      name: e.name,
      role: e.role,
      phone: e.phone,
      wage: jsString(e.dailyWage),
      ot: e.otRate != null ? jsString(e.otRate) : '',
      allowances: [for (final a in e.allowances) AllowanceDraft(id: a.id, label: a.label, amount: jsString(a.amount))],
      active: e.active,
      leftOn: e.leftOn,
      leftNote: e.leftNote,
    );
  }

  /// The employee being edited no longer exists.
  bool get missing => state.isEdit && _original == null;

  void setName(String v) => emit(state.copyWith(name: v, clearError: state.errorField == EmpField.name));
  void setRole(String v) => emit(state.copyWith(role: v));
  void setPhone(String v) => emit(state.copyWith(phone: v));
  void setWage(String v) => emit(state.copyWith(wage: v, clearError: state.errorField == EmpField.wage));
  void setOt(String v) => emit(state.copyWith(ot: v, clearError: state.errorField == EmpField.ot));
  void setLeftNote(String v) => emit(state.copyWith(leftNote: v));
  void setLeftOn(String v) => emit(state.copyWith(leftOn: v));

  /// Active toggle: turning it off fills "Left on" with today when empty.
  void setActive(bool v) => emit(state.copyWith(active: v, leftOn: (!v && state.leftOn.isEmpty) ? todayStr() : state.leftOn));

  /// `+ Food` / `+ Vehicle` / `+ Other` (empty label).
  void addAllowance(String label) => emit(
    state.copyWith(
      allowances: [
        ...state.allowances,
        AllowanceDraft(id: SitePayRepository.newAllowanceId(), label: label, amount: ''),
      ],
      clearError: state.errorField == EmpField.allowances,
    ),
  );

  void setAllowanceLabel(String id, String v) => emit(
    state.copyWith(
      allowances: [for (final a in state.allowances) a.id == id ? a.copyWith(label: v) : a],
      clearError: state.errorField == EmpField.allowances,
    ),
  );
  void setAllowanceAmount(String id, String v) => emit(
    state.copyWith(
      allowances: [for (final a in state.allowances) a.id == id ? a.copyWith(amount: v) : a],
      clearError: state.errorField == EmpField.allowances,
    ),
  );
  void removeAllowance(String id) => emit(state.copyWith(allowances: state.allowances.where((a) => a.id != id).toList(), clearError: state.errorField == EmpField.allowances));

  EmployeeInput _input() => EmployeeInput(
    name: state.name,
    wage: state.wage,
    ot: state.ot,
    allowances: [for (final a in state.allowances) AllowanceInput(id: a.id, label: a.label, amount: a.amount)],
    active: state.active,
    role: state.role,
    phone: state.phone,
    leftOn: state.leftOn,
    leftNote: state.leftNote,
  );

  static EmpField _fieldOf(String key) => switch (key) {
    'Name is required.' => EmpField.name,
    'Daily wage must be greater than 0.' => EmpField.wage,
    'OT rate must be greater than 0 (or leave empty).' => EmpField.ot,
    'Every allowance needs a label.' => EmpField.allowances,
    'Allowance "{label}" needs an amount greater than 0.' => EmpField.allowances,
    _ => EmpField.other,
  };

  /// Validates. `null` = invalid (the error is in the state); otherwise the
  /// questions to ask before [commit].
  FormPlan? prepare() {
    final v = checkEmployee(_input());
    if (!v.isOk) {
      emit(state.withError(v.error!, v.errorVars, _fieldOf(v.error!)));
      return null;
    }
    if (missing) {
      emit(state.withError('Employee not found.', null, EmpField.other));
      return null;
    }
    final d = v.value!;
    final confirms = <FormConfirm>[];
    final o = _original;
    if (o == null && _repo.employeeNameExists(d.name)) confirms.add(FormConfirm.duplicateName);
    var unpaid = 0.0;
    if (o != null && o.active != state.active) {
      if (!state.active) {
        confirms.add(FormConfirm.makeInactive);
        final books = Books(_repo.state);
        unpaid = r2(_repo.state.attendance.fold<double>(0, (s, r) => (r.employeeId == o.id && !r.isPaid) ? s + books.calc(r).total : s));
      } else {
        confirms.add(FormConfirm.reactivate);
      }
    }
    return FormPlan(confirms, unpaid: unpaid);
  }

  /// Saves (call after [prepare] returned a plan and the user agreed).
  Result<Employee> commit() {
    final r = _original == null ? _repo.addEmployee(_input()) : _repo.editEmployee(_original.id, _input());
    if (!r.isOk) emit(state.withError(r.error!, r.errorVars, _fieldOf(r.error!)));
    return r;
  }
}
