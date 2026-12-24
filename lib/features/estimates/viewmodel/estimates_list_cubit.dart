import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/estimate.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import 'estimate_data.dart';

/// One row of an estimates list.
class EstimateRowData extends Equatable {
  const EstimateRowData({required this.data, required this.siteName});
  final EstimateData data;
  final String siteName;

  Estimate get estimate => data.estimate;
  @override
  List<Object?> get props => [data, siteName];
}

class EstimatesListState extends Equatable {
  const EstimatesListState({this.rows = const [], this.site, this.totalAll = 0});
  final List<EstimateRowData> rows;

  /// Set for the per-site list; null for the global `/estimates`.
  final Site? site;
  final int totalAll;

  bool get isEmpty => rows.isEmpty;

  factory EstimatesListState.from(AppState s, String? siteId) {
    final site = siteId == null ? null : s.siteById(siteId);
    final list = newestFirst(s.estimates.where((e) => siteId == null || e.siteId == siteId));
    return EstimatesListState(
      site: site,
      totalAll: s.estimates.length,
      rows: [
        for (final e in list)
          () {
            final st = s.siteById(e.siteId);
            return EstimateRowData(data: EstimateData.of(e, st), siteName: st?.name ?? '');
          }(),
      ],
    );
  }

  @override
  List<Object?> get props => [rows, site, totalAll];
}

/// Saved estimates of one site (`/sites/:id/estimates`) or of every site
/// (`/estimates`), newest first, with duplicate and delete.
class EstimatesListCubit extends Cubit<EstimatesListState> {
  EstimatesListCubit(this._repo, {this.siteId}) : super(EstimatesListState.from(_repo.state, siteId)) {
    _sub = _repo.stream.listen((s) => emit(EstimatesListState.from(s, siteId)));
  }

  final SitePayRepository _repo;
  final String? siteId;
  late final StreamSubscription<AppState> _sub;

  /// New number = max + 1, date today (repository rule). Result error = English key.
  Result<Estimate> duplicate(String id) => _repo.duplicateEstimate(id);

  void delete(String id) => _repo.deleteEstimate(id);

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
