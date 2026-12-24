import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/js_compat.dart';
import '../../../core/utils/number_format.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/inputs.dart';

class SetupState extends Equatable {
  const SetupState({
    this.step = 1,
    this.siteType = 'contract',
    this.materialIncluded = true,
    this.allowances = const [],
    this.error,
    this.errorVars,
    this.added = '',
    this.formEpoch = 0,
  });

  /// 1 Welcome · 2 First site · 3 First employee · 4 Daily attendance · 5 Backup
  final int step;
  final String siteType;
  final bool materialIncluded;
  final List<AllowanceInput> allowances;

  /// English key of the validation message.
  final String? error;
  final Map<String, Object?>? errorVars;

  /// Name just saved on this step (shows "Added: …" + Add another).
  final String added;

  /// Bumped whenever the form fields must be cleared.
  final int formEpoch;

  static const int steps = 5;

  SetupState copyWith({
    int? step,
    String? siteType,
    bool? materialIncluded,
    List<AllowanceInput>? allowances,
    String? error,
    Map<String, Object?>? errorVars,
    bool clearError = false,
    String? added,
    int? formEpoch,
  }) => SetupState(
    step: step ?? this.step,
    siteType: siteType ?? this.siteType,
    materialIncluded: materialIncluded ?? this.materialIncluded,
    allowances: allowances ?? this.allowances,
    error: clearError ? null : (error ?? this.error),
    errorVars: clearError ? null : (errorVars ?? this.errorVars),
    added: added ?? this.added,
    formEpoch: formEpoch ?? this.formEpoch,
  );

  @override
  List<Object?> get props => [step, siteType, materialIncluded, allowances, error, errorVars, added, formEpoch];
}

/// First-run tour (web `Setup`). Saves through the repository use-cases, so the
/// validation and messages are the web's.
class SetupCubit extends Cubit<SetupState> {
  SetupCubit(this._repo) : super(const SetupState());
  final SitePayRepository _repo;

  void _go(int n) => emit(state.copyWith(step: n.clamp(1, SetupState.steps), clearError: true, added: '', allowances: const []));
  void next() => _go(state.step + 1);
  void back() => _go(state.step - 1);

  void setType(String t) => emit(state.copyWith(siteType: t, clearError: true));
  void setMaterialIncluded(bool v) => emit(state.copyWith(materialIncluded: v));

  bool hasAllowance(String label) => state.allowances.any((a) => a.label.trim().toLowerCase() == label.toLowerCase());
  void addAllowance(String label) => emit(
    state.copyWith(
      allowances: [
        ...state.allowances,
        AllowanceInput(id: SitePayRepository.newAllowanceId(), label: label, amount: ''),
      ],
    ),
  );
  void removeAllowance(String id) => emit(state.copyWith(allowances: state.allowances.where((a) => a.id != id).toList()));
  void editAllowance(String id, {String? label, String? amount}) => emit(
    state.copyWith(
      allowances: [for (final a in state.allowances) a.id == id ? AllowanceInput(id: a.id, label: label ?? a.label, amount: amount ?? a.amount) : a],
    ),
  );

  /// "Save & next" on the site step.
  bool saveSite(String name, String amount) {
    final r = _repo.addSite(SiteInput(name: name, type: state.siteType, amount: amount, materialIncluded: state.materialIncluded));
    if (!r.isOk) {
      emit(state.copyWith(error: r.error, errorVars: r.errorVars));
      return false;
    }
    emit(state.copyWith(clearError: true, added: r.value!.name, formEpoch: state.formEpoch + 1, materialIncluded: true));
    return true;
  }

  /// "Save & next" on the employee step.
  bool saveEmployee(String name, String wage, String ot) {
    final r = _repo.addEmployee(EmployeeInput(name: name, wage: wage, ot: ot, allowances: state.allowances));
    if (!r.isOk) {
      emit(state.copyWith(error: r.error, errorVars: r.errorVars));
      return false;
    }
    emit(state.copyWith(clearError: true, added: r.value!.name, formEpoch: state.formEpoch + 1, allowances: const []));
    return true;
  }

  /// "Add another site/employee".
  void addAnother() => emit(state.copyWith(added: '', clearError: true, formEpoch: state.formEpoch + 1));

  /// Hint for the OT-rate field.
  static String otHint(String wage, String fallback) {
    final w = parseNum(wage);
    return w > 0 ? '${r2(w / 8)}' : fallback;
  }

  /// Finish or skip: the tour is not shown again.
  Future<void> complete() => _repo.markSetupDone();
}
