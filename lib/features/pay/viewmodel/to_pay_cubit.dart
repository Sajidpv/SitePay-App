import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_state.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../domain/suppliers.dart';
import '../../../domain/wages.dart';
import 'filter_cubit.dart';

/// What a pay dialog needs to know about the card it was opened from.
class PayTarget {
  PayTarget({required this.group, required this.note, required this.other, required this.siteIds, this.partial = false});
  final PayGroup group;

  /// Filter summary shown in the confirm ("Filters: …").
  final String note;

  /// Other unpaid days of the employee that stay unpaid.
  final int other;
  final List<String> siteIds;

  /// Opened with "Pay part…" (empty amount, focused).
  final bool partial;
}

/// Oldest unpaid / last purchase dates of a supplier card.
class SupDates extends Equatable {
  const SupDates(this.oldest, this.last);
  final String oldest;
  final String last;
  @override
  List<Object?> get props => [oldest, last];
}

class ToPayState extends Equatable {
  const ToPayState({
    required this.rev,
    required this.filters,
    required this.sort,
    required this.view,
    required this.dates,
    required this.shopsOwedAll,
    this.showDone = false,
    this.showAdvance = false,
    this.expanded = const {},
  });

  /// Bumped on every data change (the derived [view] is not Equatable).
  final int rev;
  final Filters filters;

  /// `due` (most due first) | `name`
  final String sort;
  final ToPayView view;

  /// supplier key -> dates (cards of the shops section).
  final Map<String, SupDates> dates;

  /// Shops we owe, before the search box (all time).
  final int shopsOwedAll;
  final bool showDone;
  final bool showAdvance;

  /// Employee ids whose "Show breakdown" is open.
  final Set<String> expanded;

  bool get hasFilters => filters.q.trim().isNotEmpty || filters.siteIds.isNotEmpty || filters.empIds.isNotEmpty;
  bool get siteFilterOn => filters.siteIds.isNotEmpty;
  bool get searching => filters.q.trim().isNotEmpty;

  ToPayState copyWith({
    int? rev,
    Filters? filters,
    String? sort,
    ToPayView? view,
    Map<String, SupDates>? dates,
    int? shopsOwedAll,
    bool? showDone,
    bool? showAdvance,
    Set<String>? expanded,
  }) => ToPayState(
    rev: rev ?? this.rev,
    filters: filters ?? this.filters,
    sort: sort ?? this.sort,
    view: view ?? this.view,
    dates: dates ?? this.dates,
    shopsOwedAll: shopsOwedAll ?? this.shopsOwedAll,
    showDone: showDone ?? this.showDone,
    showAdvance: showAdvance ?? this.showAdvance,
    expanded: expanded ?? this.expanded,
  );

  @override
  List<Object?> get props => [rev, filters, sort, showDone, showAdvance, expanded];
}

/// View-model of the "To pay" screen: wages per employee + shop dues.
/// Numbers come only from `domain/wages.dart` `toPayView`.
class ToPayCubit extends Cubit<ToPayState> {
  ToPayCubit(this._repo, this._filters) : super(_build(_repo.state, _filters.state.filters, 'due', 0, null)) {
    _subs = [_repo.stream.listen((_) => _refresh()), _filters.stream.listen((_) => _refresh())];
  }

  final SitePayRepository _repo;
  final FilterCubit _filters;
  late final List<StreamSubscription<dynamic>> _subs;
  int _rev = 0;

  static ToPayState _build(AppState s, Filters f, String sort, int rev, ToPayState? prev) {
    final v = toPayView(s, f, sortByDue: sort == 'due');
    final dates = {
      for (final x in [...v.supDue, ...v.supAdv])
        x.key: () {
          final d = supDates(s, x.key);
          return SupDates(d.oldest, d.last);
        }(),
    };
    return ToPayState(
      rev: rev,
      filters: f,
      sort: sort,
      view: v,
      dates: dates,
      shopsOwedAll: suppliersDue(s).list.length,
      showDone: prev?.showDone ?? false,
      showAdvance: prev?.showAdvance ?? false,
      expanded: prev?.expanded ?? const {},
    );
  }

  void _refresh() => emit(_build(_repo.state, _filters.state.filters, state.sort, ++_rev, state));

  void setSort(String sort) {
    if (sort == state.sort) return;
    emit(_build(_repo.state, state.filters, sort, ++_rev, state));
  }

  void toggleDone() => emit(state.copyWith(showDone: !state.showDone));
  void toggleAdvance() => emit(state.copyWith(showAdvance: !state.showAdvance));

  void toggleBreakdown(String empId) {
    final e = {...state.expanded};
    e.contains(empId) ? e.remove(empId) : e.add(empId);
    emit(state.copyWith(expanded: e));
  }

  /// The pay dialog for a card (web `PayCard.dlg`).
  PayTarget targetFor(PayGroup g, {bool partial = false}) => PayTarget(
    group: g,
    note: filterSummary(state.filters.copyWith(status: 'unpaid'), _repo.state),
    other: (state.view.unpaidAll[g.emp.id] ?? 0) - g.recs.length,
    siteIds: state.filters.siteIds,
    partial: partial,
  );

  @override
  Future<void> close() {
    for (final s in _subs) {
      s.cancel();
    }
    return super.close();
  }
}
