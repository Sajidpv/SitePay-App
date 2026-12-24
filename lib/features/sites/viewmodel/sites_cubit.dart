import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/calc.dart';
import '../../../domain/filters.dart';
import '../../../domain/inputs.dart';
import '../../../domain/lists.dart';
import 'site_data.dart';

/// One card of the Sites tab.
class SiteCardData extends Equatable {
  const SiteCardData({required this.site, required this.money, required this.estimates});
  final Site site;
  final SiteMoney money;
  final int estimates;

  String get status => site.effectiveStatus;

  @override
  List<Object?> get props => [site, money, estimates];
}

class SitesState extends Equatable {
  const SitesState({
    this.filters = const Filters(status: 'active'),
    this.cards = const [],
    this.counts = const {},
    this.total = 0,
    this.received = 0,
    this.balance = 0,
    this.recover = 0,
    this.openEstimates = 0,
  });

  /// `status` ('all' | active | onhold | completed | cancelled), `type`, `q`, `due`.
  final Filters filters;
  final List<SiteCardData> cards;

  /// Sites per status (+ `all`).
  final Map<String, int> counts;

  /// Sites in the book (before filters).
  final int total;
  final double received;
  final double balance;
  final double recover;
  final int openEstimates;

  bool get isEmpty => total == 0;
  bool get noMatch => total > 0 && cards.isEmpty;
  bool get filtered => filters.status != 'active' || filters.type != 'all' || filters.q.isNotEmpty || filters.due;

  factory SitesState.from(AppState s, Filters f) {
    final list = sitesList(s, f);
    final books = Books(s);
    final est = <String, int>{};
    for (final e in s.estimates) {
      est[e.siteId] = (est[e.siteId] ?? 0) + 1;
    }
    return SitesState(
      filters: f,
      cards: [
        for (final x in list.shown)
          SiteCardData(
            site: x,
            money: SiteMoney.of(s, x, books: books),
            estimates: est[x.id] ?? 0,
          ),
      ],
      counts: Map.unmodifiable(list.counts),
      total: s.sites.length,
      received: list.received,
      balance: list.balance,
      recover: list.recover,
      openEstimates: s.estimates.length,
    );
  }

  @override
  List<Object?> get props => [filters, cards, counts, total, received, balance, recover, openEstimates];
}

/// View-model of the Sites tab: filters + list + the card actions
/// (status change, delete). All numbers come from `sitesList` / `siteFigures`.
class SitesCubit extends Cubit<SitesState> {
  SitesCubit(this._repo, {Filters? filters}) : super(SitesState.from(_repo.state, filters ?? Filters.forKey('sites'))) {
    _sub = _repo.stream.listen((s) => emit(SitesState.from(s, state.filters)));
  }

  final SitePayRepository _repo;
  late final StreamSubscription<AppState> _sub;

  void _setFilters(Filters f) => emit(SitesState.from(_repo.state, f));

  void setStatus(String status) => _setFilters(state.filters.copyWith(status: status));
  void setType(String type) => _setFilters(state.filters.copyWith(type: type));
  void setQuery(String q) => _setFilters(state.filters.copyWith(q: q));
  void toggleDue() => _setFilters(state.filters.copyWith(due: !state.filters.due));
  void clearFilters() => _setFilters(Filters.forKey('sites'));

  /// Delete numbers for the confirm dialog (null when the site is gone).
  SiteDeletePlan? deletePlan(String siteId) {
    final site = _repo.state.siteById(siteId);
    return site == null ? null : SiteDeletePlan.of(_repo.state, site);
  }

  /// Cascade delete through the repository use-case.
  void deleteSite(String siteId) => _repo.deleteSite(siteId);

  Result<Site> changeStatus(String siteId, SiteStatusInput i) => _repo.setSiteStatus(siteId, i);

  /// Sites to choose from in the report picker / estimate picker.
  List<Site> get allSites => _repo.state.sites;

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
