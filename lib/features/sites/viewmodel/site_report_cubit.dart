import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_state.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import 'site_report_document.dart';

class ReportNotice extends Equatable {
  const ReportNotice(this.id, this.text, {this.error = false});
  final int id;

  /// English i18n key.
  final String text;
  final bool error;
  @override
  List<Object?> get props => [id, text, error];
}

class SiteReportState extends Equatable {
  const SiteReportState({required this.filters, this.doc, this.rangeError = false, this.busy = false, this.notice, this.gone = false, this.copyFallback});
  final Filters filters;
  final SiteReportDocument? doc;

  /// Custom period incomplete / reversed.
  final bool rangeError;
  final bool busy;
  final ReportNotice? notice;
  final bool gone;

  /// Clipboard failed: show this text in a selectable dialog.
  final String? copyFallback;

  SiteReportState copyWith({Filters? filters, Object? doc = _k, bool? rangeError, bool? busy, Object? notice = _k, bool? gone, Object? copyFallback = _k}) => SiteReportState(
    filters: filters ?? this.filters,
    doc: doc == _k ? this.doc : doc as SiteReportDocument?,
    rangeError: rangeError ?? this.rangeError,
    busy: busy ?? this.busy,
    notice: notice == _k ? this.notice : notice as ReportNotice?,
    gone: gone ?? this.gone,
    copyFallback: copyFallback == _k ? this.copyFallback : copyFallback as String?,
  );

  @override
  List<Object?> get props => [filters, doc, rangeError, busy, notice, gone, copyFallback];
}

const Object _k = Object();

/// View-model of `/sites/:id/report`: period filter → [SiteReportDocument],
/// plus the share actions (WhatsApp / Copy now, PDF through `SiteReportPdf`).
class SiteReportCubit extends Cubit<SiteReportState> {
  SiteReportCubit(this._repo, this.siteId, this._clipboard, this._share, {Filters? filters}) : super(_build(_repo.state, siteId, filters ?? const Filters())) {
    _sub = _repo.stream.listen((s) => emit(_build(s, siteId, state.filters).copyWith(notice: state.notice, busy: state.busy)));
  }

  final SitePayRepository _repo;
  final String siteId;
  final ClipboardService _clipboard;
  final ShareService _share;
  late final StreamSubscription<AppState> _sub;
  int _n = 0;

  static SiteReportState _build(AppState s, String id, Filters f) {
    final site = s.siteById(id);
    if (site == null) return SiteReportState(filters: f, gone: true);
    if (!periodRange(f).valid) return SiteReportState(filters: f, rangeError: true);
    return SiteReportState(filters: f, doc: SiteReportDocument.build(s, site, f));
  }

  void setPeriod(String period, {String from = '', String to = ''}) =>
      emit(_build(_repo.state, siteId, state.filters.copyWith(period: period, from: from, to: to)).copyWith(notice: state.notice));

  String get text => state.doc == null ? '' : buildSiteReportText(state.doc!);

  Future<void> whatsApp() async {
    if (state.doc == null) return;
    final ok = await _share.whatsApp(text);
    if (!ok) emit(state.copyWith(notice: ReportNotice(++_n, 'Could not open WhatsApp', error: true)));
  }

  Future<void> copy() async {
    if (state.doc == null) return;
    final ok = await _clipboard.copy(text);
    if (ok) {
      emit(state.copyWith(notice: ReportNotice(++_n, 'Copied')));
    } else {
      emit(state.copyWith(copyFallback: text));
    }
  }

  void clearCopyFallback() => emit(state.copyWith(copyFallback: null));

  /// PDF: delegates to `SiteReportPdf.handler` (DOC-HOOK).
  Future<void> pdf() async {
    final doc = state.doc;
    if (doc == null || state.busy) return;
    final h = SiteReportPdf.handler; // DOC-HOOK
    if (h == null) {
      emit(state.copyWith(notice: ReportNotice(++_n, 'PDF is not available yet', error: true)));
      return;
    }
    emit(state.copyWith(busy: true));
    var ok = false;
    try {
      ok = await h(doc);
    } catch (_) {
      ok = false;
    }
    emit(state.copyWith(busy: false, notice: ok ? null : ReportNotice(++_n, 'Could not create PDF', error: true)));
  }

  /// Print dialog: delegates to `SiteReportPdf.printHandler`.
  Future<void> print() async {
    final doc = state.doc;
    final h = SiteReportPdf.printHandler;
    if (doc == null || state.busy || h == null) return;
    emit(state.copyWith(busy: true));
    var ok = false;
    try {
      ok = await h(doc);
    } catch (_) {
      ok = false;
    }
    emit(state.copyWith(busy: false, notice: ok ? null : ReportNotice(++_n, 'Could not create PDF', error: true)));
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
