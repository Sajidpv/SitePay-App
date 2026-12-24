import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/l10n.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/inputs.dart';
import 'site_data.dart';

/// Which field a validation message belongs to.
enum SiteField { name, amount }

class SiteFormState extends Equatable {
  const SiteFormState({
    this.name = '',
    this.type = 'contract',
    this.amount = '',
    this.materialIncluded = true,
    this.clientName = '',
    this.clientPhone = '',
    this.location = '',
    this.errorField,
    this.error,
    this.confirmExpenses = 0,
    this.saved,
  });

  final String name;

  /// `contract` | `normal`
  final String type;
  final String amount;
  final bool materialIncluded;
  final String clientName;
  final String clientPhone;
  final String location;
  final SiteField? errorField;

  /// English i18n key of the validation message.
  final String? error;

  /// > 0: the user must confirm changing the materials setting (this many expenses exist).
  final int confirmExpenses;

  /// The saved site (set once; the view closes the sheet).
  final Site? saved;

  bool get isContract => type == 'contract';

  SiteFormState copyWith({
    String? name,
    String? type,
    String? amount,
    bool? materialIncluded,
    String? clientName,
    String? clientPhone,
    String? location,
    Object? errorField = _k,
    Object? error = _k,
    int? confirmExpenses,
    Site? saved,
  }) => SiteFormState(
    name: name ?? this.name,
    type: type ?? this.type,
    amount: amount ?? this.amount,
    materialIncluded: materialIncluded ?? this.materialIncluded,
    clientName: clientName ?? this.clientName,
    clientPhone: clientPhone ?? this.clientPhone,
    location: location ?? this.location,
    errorField: errorField == _k ? this.errorField : errorField as SiteField?,
    error: error == _k ? this.error : error as String?,
    confirmExpenses: confirmExpenses ?? this.confirmExpenses,
    saved: saved ?? this.saved,
  );

  @override
  List<Object?> get props => [name, type, amount, materialIncluded, clientName, clientPhone, location, errorField, error, confirmExpenses, saved];
}

const Object _k = Object();

enum SiteSubmit { saved, invalid, needsConfirm }

/// Add / edit site form (web `SiteForm`). Validation + persistence are the
/// repository's (`addSite` / `editSite`), so messages are the web's.
class SiteFormCubit extends Cubit<SiteFormState> {
  SiteFormCubit(this._repo, {this.site})
    : super(
        site == null
            ? const SiteFormState()
            : SiteFormState(
                name: site.name,
                type: site.type,
                amount: site.contractAmount != null ? plainNum(site.contractAmount!) : '',
                materialIncluded: site.matIncluded,
                clientName: site.clientName,
                clientPhone: site.clientPhone,
                location: site.location,
              ),
      );

  final SitePayRepository _repo;

  /// The site being edited (null = new).
  final Site? site;

  bool get isEdit => site != null;

  void setName(String v) => emit(state.copyWith(name: v, errorField: null, error: null));
  void setType(String v) => emit(state.copyWith(type: v, errorField: null, error: null));
  void setAmount(String v) => emit(state.copyWith(amount: v, errorField: null, error: null));
  void setMaterialIncluded(bool v) => emit(state.copyWith(materialIncluded: v));
  void setClientName(String v) => emit(state.copyWith(clientName: v));
  void setClientPhone(String v) => emit(state.copyWith(clientPhone: v));
  void setLocation(String v) => emit(state.copyWith(location: v));

  SiteInput get _input => SiteInput(
    name: state.name,
    type: state.type,
    amount: state.amount,
    materialIncluded: state.materialIncluded,
    clientName: state.clientName,
    clientPhone: state.clientPhone,
    location: state.location,
  );

  /// Save. Editing a site that has expenses while flipping the materials
  /// setting asks first (`needsConfirm`) – call again with `confirmed: true`.
  SiteSubmit submit({bool confirmed = false}) {
    final v = checkSiteForForm(state);
    if (v != null) {
      emit(state.copyWith(error: v.$2, errorField: v.$1, confirmExpenses: 0));
      return SiteSubmit.invalid;
    }
    final cur = site;
    if (cur != null && !confirmed) {
      final n = _repo.expenseCountForSite(cur.id);
      final m = state.isContract ? state.materialIncluded : false;
      if (n > 0 && m != cur.matIncluded) {
        emit(state.copyWith(confirmExpenses: n));
        return SiteSubmit.needsConfirm;
      }
    }
    final r = cur == null ? _repo.addSite(_input) : _repo.editSite(cur.id, _input);
    if (!r.isOk) {
      emit(state.copyWith(error: r.error, errorField: SiteField.name, confirmExpenses: 0));
      return SiteSubmit.invalid;
    }
    emit(state.copyWith(saved: r.value, confirmExpenses: 0));
    return SiteSubmit.saved;
  }

  void dismissConfirm() => emit(state.copyWith(confirmExpenses: 0));

  /// Message of the "Change materials setting?" dialog.
  String confirmBody() {
    final name = site?.name ?? '';
    final m = state.isContract ? state.materialIncluded : false;
    return m
        ? t('Materials will be marked as included in the contract price for "{name}".', {'name': name})
        : t('Materials will be marked as not included in the contract price for "{name}".', {'name': name});
  }

  String confirmDetail(int n) => n == 1
      ? t('The 1 expense already recorded keeps its current Our cost / Recover mark. Only new material expenses use the new default.')
      : t('The {n} expenses already recorded keep their current Our cost / Recover marks. Only new material expenses use the new default.', {'n': n});
}

/// Field-level check with the web `checkSite` messages (so the right box is red).
(SiteField, String)? checkSiteForForm(SiteFormState s) {
  final r = _check(s);
  return r;
}

(SiteField, String)? _check(SiteFormState s) {
  final n = s.name.trim();
  if (n.isEmpty) return (SiteField.name, 'Site name is required.');
  if (s.isContract) {
    final res = checkSite(s.name, s.type, s.amount);
    if (!res.isOk) return (SiteField.amount, res.error!);
  }
  return null;
}
