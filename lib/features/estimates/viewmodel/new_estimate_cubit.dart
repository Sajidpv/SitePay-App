import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_state.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';

class SiteChoice extends Equatable {
  const SiteChoice({required this.site, required this.estimates});
  final Site site;
  final int estimates;
  @override
  List<Object?> get props => [site, estimates];
}

class NewEstimateState extends Equatable {
  const NewEstimateState({this.sites = const [], this.query = ''});
  final List<SiteChoice> sites;
  final String query;

  List<SiteChoice> get shown {
    final q = query.trim().toLowerCase();
    return sites.where((x) => q.isEmpty || x.site.name.toLowerCase().contains(q)).toList();
  }

  @override
  List<Object?> get props => [sites, query];
}

/// Step 1 of the quotation flow: which site? (existing, with its estimate
/// count, or a new site).
class NewEstimateCubit extends Cubit<NewEstimateState> {
  NewEstimateCubit(this._repo) : super(_build(_repo.state, '')) {
    _sub = _repo.stream.listen((s) => emit(_build(s, state.query)));
  }

  final SitePayRepository _repo;
  late final StreamSubscription<AppState> _sub;

  static NewEstimateState _build(AppState s, String q) {
    final cnt = <String, int>{};
    for (final e in s.estimates) {
      cnt[e.siteId] = (cnt[e.siteId] ?? 0) + 1;
    }
    return NewEstimateState(
      sites: [for (final x in s.sites) SiteChoice(site: x, estimates: cnt[x.id] ?? 0)],
      query: q,
    );
  }

  void setQuery(String q) => emit(NewEstimateState(sites: state.sites, query: q));

  /// Does the site already have estimates? (then its list opens first)
  bool hasEstimates(String siteId) => _repo.state.estimates.any((e) => e.siteId == siteId);

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
