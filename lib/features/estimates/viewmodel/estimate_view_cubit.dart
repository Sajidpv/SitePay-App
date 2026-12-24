import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/estimate.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import 'estimate_data.dart';

class EstimateNotice extends Equatable {
  const EstimateNotice(this.id, this.text, {this.error = false, this.vars});
  final int id;

  /// English i18n key.
  final String text;
  final bool error;
  final Map<String, Object?>? vars;
  @override
  List<Object?> get props => [id, text, error, vars];
}

class EstimateViewState extends Equatable {
  const EstimateViewState({this.data, this.gone = false, this.busy = false, this.notice, this.copyFallback});
  final EstimateData? data;
  final bool gone;
  final bool busy;
  final EstimateNotice? notice;
  final String? copyFallback;

  EstimateViewState copyWith({Object? data = _k, bool? gone, bool? busy, EstimateNotice? notice, Object? copyFallback = _k}) => EstimateViewState(
    data: data == _k ? this.data : data as EstimateData?,
    gone: gone ?? this.gone,
    busy: busy ?? this.busy,
    notice: notice ?? this.notice,
    copyFallback: copyFallback == _k ? this.copyFallback : copyFallback as String?,
  );

  @override
  List<Object?> get props => [data, gone, busy, notice, copyFallback];
}

const Object _k = Object();

/// A saved estimate: formal view + share row (PDF / WhatsApp / Copy) + duplicate / delete.
class EstimateViewCubit extends Cubit<EstimateViewState> {
  EstimateViewCubit(this._repo, this.estimateId, this._clipboard, this._share) : super(_build(_repo.state, estimateId)) {
    _sub = _repo.stream.listen((s) => emit(_build(s, estimateId).copyWith(notice: state.notice, busy: state.busy)));
  }

  final SitePayRepository _repo;
  final String estimateId;
  final ClipboardService _clipboard;
  final ShareService _share;
  late final StreamSubscription<AppState> _sub;
  int _n = 0;

  static EstimateViewState _build(AppState s, String id) {
    final e = s.estimates.where((x) => x.id == id).firstOrNull;
    if (e == null) return const EstimateViewState(gone: true);
    return EstimateViewState(data: EstimateData.of(e, s.siteById(e.siteId)));
  }

  String get text => state.data == null ? '' : buildEstimateText(state.data!);

  Future<void> whatsApp() async {
    if (state.data == null) return;
    if (!await _share.whatsApp(text)) emit(state.copyWith(notice: EstimateNotice(++_n, 'Could not open WhatsApp', error: true)));
  }

  Future<void> copy() async {
    if (state.data == null) return;
    if (await _clipboard.copy(text)) {
      emit(state.copyWith(notice: EstimateNotice(++_n, 'Copied')));
    } else {
      emit(state.copyWith(copyFallback: text));
    }
  }

  void clearCopyFallback() => emit(state.copyWith(copyFallback: null));

  Future<void> pdf() async {
    final d = state.data;
    if (d == null || state.busy) return;
    final h = EstimatePdf.handler; // DOC-HOOK
    if (h == null) {
      emit(state.copyWith(notice: EstimateNotice(++_n, 'PDF is not available yet', error: true)));
      return;
    }
    emit(state.copyWith(busy: true));
    var ok = false;
    try {
      ok = await h(d);
    } catch (_) {
      ok = false;
    }
    emit(state.copyWith(busy: false, notice: ok ? null : EstimateNotice(++_n, 'Could not create PDF', error: true)));
  }

  Future<void> print() async {
    final d = state.data;
    final h = EstimatePdf.printHandler;
    if (d == null || state.busy || h == null) return;
    emit(state.copyWith(busy: true));
    var ok = false;
    try {
      ok = await h(d);
    } catch (_) {
      ok = false;
    }
    emit(state.copyWith(busy: false, notice: ok ? null : EstimateNotice(++_n, 'Could not create PDF', error: true)));
  }

  /// Returns the new estimate or the error.
  Result<Estimate> duplicate() {
    final r = _repo.duplicateEstimate(estimateId);
    if (r.isOk) {
      emit(state.copyWith(notice: EstimateNotice(++_n, 'Estimate duplicated as {no}', vars: {'no': r.value!.no})));
    } else {
      emit(state.copyWith(notice: EstimateNotice(++_n, r.error!, error: true)));
    }
    return r;
  }

  void delete() => _repo.deleteEstimate(estimateId);

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
