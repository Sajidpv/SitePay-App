import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../domain/history.dart';
import '../pay_documents.dart';
import 'filter_cubit.dart';

/// Rows of one month in the list.
class HistMonth {
  HistMonth(this.key, this.rows);

  /// `yyyy-MM`
  final String key;
  final List<HistRow> rows;
}

class HistoryState extends Equatable {
  const HistoryState({required this.rev, required this.filters, required this.result, required this.total, this.limit = pageSize, this.reportOpen = false, this.reportBy = 'type'});

  static const int pageSize = 40;

  final int rev;
  final Filters filters;
  final HistResult result;

  /// All payments in the books (empty-state check, "Showing n of total").
  final int total;
  final int limit;
  final bool reportOpen;

  /// `type` | `date`
  final String reportBy;

  bool get isEmpty => total == 0;
  bool get narrowed => filters.empIds.isNotEmpty || filters.siteIds.isNotEmpty || filters.supKeys.isNotEmpty;
  bool get hasMore => result.rows.length > limit;

  /// First [limit] rows grouped by month, newest first.
  List<HistMonth> get months {
    final out = <HistMonth>[];
    for (final x in result.rows.take(limit)) {
      final k = x.date.length >= 7 ? x.date.substring(0, 7) : x.date;
      if (out.isNotEmpty && out.last.key == k) {
        out.last.rows.add(x);
      } else {
        out.add(HistMonth(k, [x]));
      }
    }
    return out;
  }

  HistoryState copyWith({int? rev, Filters? filters, HistResult? result, int? total, int? limit, bool? reportOpen, String? reportBy}) => HistoryState(
    rev: rev ?? this.rev,
    filters: filters ?? this.filters,
    result: result ?? this.result,
    total: total ?? this.total,
    limit: limit ?? this.limit,
    reportOpen: reportOpen ?? this.reportOpen,
    reportBy: reportBy ?? this.reportBy,
  );

  @override
  List<Object?> get props => [rev, filters, limit, reportOpen, reportBy];
}

/// View-model of the payment History: one list of wages, supplier payments and
/// money received, filtered by `histRows`; also the report screen state.
class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._repo, this._filters) : super(_make(_repo, _filters.state.filters, 0, null)) {
    _subs = [_repo.stream.listen((_) => _refresh()), _filters.stream.listen((_) => _refresh(resetLimit: true))];
  }

  final SitePayRepository _repo;
  final FilterCubit _filters;
  late final List<StreamSubscription<dynamic>> _subs;
  int _rev = 0;

  static HistoryState _make(SitePayRepository repo, Filters f, int rev, HistoryState? prev) {
    final s = repo.state;
    return HistoryState(
      rev: rev,
      filters: f,
      result: histRows(s, f),
      total: s.payouts.length + s.supplierPayments.length + s.siteReceipts.length,
      limit: prev?.limit ?? HistoryState.pageSize,
      reportOpen: prev?.reportOpen ?? false,
      reportBy: prev?.reportBy ?? 'type',
    );
  }

  void _refresh({bool resetLimit = false}) {
    final next = _make(_repo, _filters.state.filters, ++_rev, state);
    emit(resetLimit ? next.copyWith(limit: HistoryState.pageSize) : next);
  }

  void showMore() => emit(state.copyWith(limit: state.limit + HistoryState.pageSize));
  void openReport() => emit(state.copyWith(reportOpen: true));
  void closeReport() => emit(state.copyWith(reportOpen: false));
  void setReportBy(String by) => emit(state.copyWith(reportBy: by));

  /// The report of what is on screen (strings built now, in the current language).
  PaymentHistoryReportData reportData() => PaymentHistoryReportData.build(_repo.state, state.filters, state.result, by: state.reportBy);

  @override
  Future<void> close() {
    for (final s in _subs) {
      s.cancel();
    }
    return super.close();
  }
}
