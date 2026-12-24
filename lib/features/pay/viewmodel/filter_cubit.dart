import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../../../core/utils/js_compat.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/money.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../domain/suppliers.dart';

/// A site in the filter picker (`status` is null for active sites; the view
/// translates and appends it like the web `siteTag`).
class SiteOption extends Equatable {
  const SiteOption(this.id, this.name, this.status);
  final String id;
  final String name;
  final String? status;
  @override
  List<Object?> get props => [id, name, status];
}

class StaffOption extends Equatable {
  const StaffOption(this.id, this.name, this.active);
  final String id;
  final String name;
  final bool active;
  @override
  List<Object?> get props => [id, name, active];
}

class SupplierOption extends Equatable {
  const SupplierOption(this.key, this.name);
  final String key;
  final String name;
  @override
  List<Object?> get props => [key, name];
}

/// Filters of one Pay screen (`pay` = To pay, `phist` = History, `rpt` =
/// supplier ledger) plus what the pickers offer. The screen Cubits listen to it.
class FilterState extends Equatable {
  const FilterState({
    required this.filters,
    required this.defaults,
    required this.sites,
    required this.staff,
    required this.suppliers,
    this.includeInactive = false,
    this.draftMode = 'all',
    this.draftFrom = '',
    this.draftTo = '',
  });

  final Filters filters;
  final Filters defaults;
  final List<SiteOption> sites;
  final List<StaffOption> staff;
  final List<SupplierOption> suppliers;

  /// "Include inactive staff" tick of the staff picker.
  final bool includeInactive;

  /// Period sheet draft (web `PeriodSheet` local state).
  final String draftMode;
  final String draftFrom;
  final String draftTo;

  bool get draftBad => draftMode == 'custom' && !DateRange(draftFrom, draftTo).valid;

  bool get periodActive => filters.period != defaults.period;
  bool get siteActive => filters.siteIds.isNotEmpty;
  bool get staffActive => filters.empIds.isNotEmpty;
  bool get supplierActive => filters.supKeys.isNotEmpty;
  bool get hasQuery => filters.q.trim().isNotEmpty;
  bool get anyActive => filters != defaults;

  /// Staff shown in the picker: active ones (all when [includeInactive]) and
  /// anyone already ticked.
  List<StaffOption> get staffShown => [
    for (final e in staff)
      if (e.active || includeInactive || filters.empIds.contains(e.id)) e,
  ];

  FilterState copyWith({
    Filters? filters,
    List<SiteOption>? sites,
    List<StaffOption>? staff,
    List<SupplierOption>? suppliers,
    bool? includeInactive,
    String? draftMode,
    String? draftFrom,
    String? draftTo,
  }) => FilterState(
    filters: filters ?? this.filters,
    defaults: defaults,
    sites: sites ?? this.sites,
    staff: staff ?? this.staff,
    suppliers: suppliers ?? this.suppliers,
    includeInactive: includeInactive ?? this.includeInactive,
    draftMode: draftMode ?? this.draftMode,
    draftFrom: draftFrom ?? this.draftFrom,
    draftTo: draftTo ?? this.draftTo,
  );

  @override
  List<Object?> get props => [filters, defaults, sites, staff, suppliers, includeInactive, draftMode, draftFrom, draftTo];
}

/// Owns the combinable filters of a Pay screen (web `getF/setF`).
class FilterCubit extends Cubit<FilterState> {
  FilterCubit(this._repo, this.key, {Filters? initial}) : super(_make(_repo.state, Filters.forKey(key), initial ?? Filters.forKey(key))) {
    _sub = _repo.stream.listen((s) => emit(state.copyWith(sites: _sites(s), staff: _staff(s), suppliers: _suppliers(s))));
  }

  final SitePayRepository _repo;

  /// Web filter key: `pay` | `phist` | `rpt`.
  final String key;
  late final StreamSubscription<AppState> _sub;

  static FilterState _make(AppState s, Filters defaults, Filters f) => FilterState(filters: f, defaults: defaults, sites: _sites(s), staff: _staff(s), suppliers: _suppliers(s));

  static List<SiteOption> _sites(AppState s) => [for (final x in s.sites) SiteOption(x.id, x.name, x.isOpen ? null : siteStatusLabelEn(x.effectiveStatus))];
  static List<StaffOption> _staff(AppState s) => [for (final e in s.employees) StaffOption(e.id, e.name, e.active)];
  static List<SupplierOption> _suppliers(AppState s) {
    final l = supplierLedger(s).toList()..sort((a, b) => jsLocaleCompare(a.name, b.name));
    return [for (final x in l) SupplierOption(x.key, x.name)];
  }

  // ---- period -------------------------------------------------------------

  void setPeriod(String p) => emit(
    state.copyWith(
      filters: state.filters.copyWith(period: p, from: '', to: ''),
      draftMode: p,
    ),
  );

  /// Opens the period sheet: the draft starts from the current filter.
  void beginPeriodEdit() {
    final f = state.filters;
    emit(state.copyWith(draftMode: f.period, draftFrom: f.from.isNotEmpty ? f.from : addDays(todayStr(), -6), draftTo: f.to.isNotEmpty ? f.to : todayStr()));
  }

  /// A row of the period sheet. Returns true when the sheet should close.
  bool pickPeriod(String k) {
    if (k == 'custom') {
      emit(state.copyWith(draftMode: 'custom'));
      if (DateRange(state.draftFrom, state.draftTo).valid) {
        emit(
          state.copyWith(
            filters: state.filters.copyWith(period: 'custom', from: state.draftFrom, to: state.draftTo),
          ),
        );
      }
      return false;
    }
    setPeriod(k);
    return true;
  }

  /// Custom from / to changed (applied only when both are set and in order).
  void setDraftRange({String? from, String? to}) {
    final nf = from ?? state.draftFrom, nt = to ?? state.draftTo;
    var next = state.copyWith(draftFrom: nf, draftTo: nt);
    if (DateRange(nf, nt).valid) {
      next = next.copyWith(filters: state.filters.copyWith(period: 'custom', from: nf, to: nt));
    }
    emit(next);
  }

  // ---- lists / search / type ------------------------------------------------

  void setQuery(String q) {
    if (q == state.filters.q) return;
    emit(state.copyWith(filters: state.filters.copyWith(q: q)));
  }

  void setType(String type) => emit(state.copyWith(filters: state.filters.copyWith(type: type)));

  List<String> _toggle(List<String> l, String id) => l.contains(id)
      ? [
          for (final x in l)
            if (x != id) x,
        ]
      : [...l, id];

  void toggleSite(String id) => emit(state.copyWith(filters: state.filters.copyWith(siteIds: _toggle(state.filters.siteIds, id))));
  void selectAllSites() => emit(state.copyWith(filters: state.filters.copyWith(siteIds: ['none', ...state.sites.map((e) => e.id)])));
  void clearSites() => emit(state.copyWith(filters: state.filters.copyWith(siteIds: const [])));

  void toggleStaff(String id) => emit(state.copyWith(filters: state.filters.copyWith(empIds: _toggle(state.filters.empIds, id))));
  void selectAllStaff() {
    final ids = {...state.filters.empIds, ...state.staffShown.map((e) => e.id)}.toList();
    emit(state.copyWith(filters: state.filters.copyWith(empIds: ids)));
  }

  void clearStaff() => emit(state.copyWith(filters: state.filters.copyWith(empIds: const [])));
  void toggleIncludeInactive() => emit(state.copyWith(includeInactive: !state.includeInactive));

  void toggleSupplier(String k) => emit(state.copyWith(filters: state.filters.copyWith(supKeys: _toggle(state.filters.supKeys, k))));
  void selectAllSuppliers() => emit(state.copyWith(filters: state.filters.copyWith(supKeys: ['', ...state.suppliers.map((e) => e.key)])));
  void clearSuppliers() => emit(state.copyWith(filters: state.filters.copyWith(supKeys: const [])));

  // ---- categories / status / paid-by (Reports) -------------------------------

  void toggleCategory(String id) => emit(state.copyWith(filters: state.filters.copyWith(catIds: _toggle(state.filters.catIds, id))));
  void selectAllCategories() => emit(state.copyWith(filters: state.filters.copyWith(catIds: [...ExpCat.keys])));
  void clearCategories() => emit(state.copyWith(filters: state.filters.copyWith(catIds: const [])));
  void setStatus(String v) => emit(state.copyWith(filters: state.filters.copyWith(status: v)));
  void setPayBy(String v) => emit(state.copyWith(filters: state.filters.copyWith(payBy: v)));

  /// Replace all filters at once (deep links).
  void apply(Filters f) => emit(state.copyWith(filters: f, draftMode: f.period));

  /// Back to the screen's defaults ("Clear all" / "Clear filters").
  void clearAll() => emit(state.copyWith(filters: state.defaults, draftMode: state.defaults.period));

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}

/// `SiteStatus.labelEn` lookup (kept as a function so the cubit file has one import).
String siteStatusLabelEn(String status) => SiteStatus.labelEn[status] ?? 'Active';
