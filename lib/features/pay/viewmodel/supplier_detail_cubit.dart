import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../domain/reports.dart';
import '../pay_documents.dart';
import 'filter_cubit.dart';

class SupplierDetailState extends Equatable {
  const SupplierDetailState({required this.rev, required this.key, required this.filters, required this.data});
  final int rev;

  /// Lower-case supplier key.
  final String key;
  final Filters filters;
  final SupplierDetailData data;

  bool get exists => data.sup != null;

  @override
  List<Object?> get props => [rev, key, filters];
}

/// Ledger of one supplier (web `SupplierDetail`): all-time credit / paid / due
/// plus the purchases and payments inside the chosen period and sites.
class SupplierDetailCubit extends Cubit<SupplierDetailState> {
  SupplierDetailCubit(this._repo, this._filters, String key) : super(_make(_repo, _filters.state.filters, key, 0)) {
    _subs = [_repo.stream.listen((_) => _refresh()), _filters.stream.listen((_) => _refresh())];
  }

  final SitePayRepository _repo;
  final FilterCubit _filters;
  late final List<StreamSubscription<dynamic>> _subs;
  int _rev = 0;

  static SupplierDetailState _make(SitePayRepository repo, Filters f, String key, int rev) =>
      SupplierDetailState(rev: rev, key: key, filters: f, data: supplierDetail(repo.state, key, f, periodRange(f)));

  void _refresh() => emit(_make(_repo, _filters.state.filters, state.key, ++_rev));

  /// Statement data for Copy / WhatsApp / PDF (strings built now).
  SupplierStatementData statement() {
    final s = _repo.state;
    final f = state.filters;
    return SupplierStatementData(
      detail: state.data,
      siteNames: {for (final x in s.sites) x.id: x.name},
      periodText: periodLabel(f),
      filterText: filterSummary(f.copyWith(catIds: const [], empIds: const [], status: 'all'), s),
      generatedOn: todayStr(),
    );
  }

  @override
  Future<void> close() {
    for (final s in _subs) {
      s.cancel();
    }
    return super.close();
  }
}
