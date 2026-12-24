import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../../../platform/file_service.dart';
import '../../../platform/print_service.dart';
import 'doc_model.dart';
import 'doc_number.dart';
import 'doc_renderer.dart';

/// A PDF made from a [DocModel].
class PdfFile {
  const PdfFile({required this.bytes, required this.pages, required this.fileName});
  final Uint8List bytes;
  final int pages;
  final String fileName;
}

/// Builds, saves / shares and prints formal documents. No UI.
class DocumentService {
  DocumentService({required this.files, required this.printer, this.renderer = const DocRenderer(), bool? preferShare, String Function()? today})
    : preferShare = preferShare ?? !kIsWeb,
      _today = today ?? todayStr;

  final FileService files;
  final PrintService printer;
  final DocRenderer renderer;

  /// Mobile: share sheet; web: browser download.
  final bool preferShare;
  final String Function() _today;

  /// `sitepay-estimate-EST-0001-2026-12-20.pdf`
  String fileNameOf(DocModel m) => 'sitepay-${safeFileName(m.fileStem)}-${_today()}.pdf';

  Future<PdfFile> build(DocModel m, {DocProgress? onProgress}) async {
    final r = await renderer.renderPdf(m, onProgress: onProgress);
    return PdfFile(bytes: r.pdf, pages: r.pageCount, fileName: fileNameOf(m));
  }

  /// Builds the PDF and saves it (web download) or opens the share sheet.
  Future<SaveOutcome> sharePdf(DocModel m, {DocProgress? onProgress}) async {
    final f = await build(m, onProgress: onProgress);
    return files.saveBytes(f.fileName, f.bytes, mime: 'application/pdf', preferShare: preferShare);
  }

  /// Builds the PDF and opens the print dialog.
  Future<bool> printDoc(DocModel m, {DocProgress? onProgress}) async {
    final f = await build(m, onProgress: onProgress);
    return printer.printPdf(f.bytes, name: f.fileName);
  }
}

/// A one-shot message for the view to toast (English i18n key).
class DocNotice extends Equatable {
  const DocNotice(this.id, this.text, {this.error = false});
  final int id;
  final String text;
  final bool error;
  @override
  List<Object?> get props => [id, text, error];
}

class DocumentState extends Equatable {
  const DocumentState({this.busy = false, this.done = 0, this.total = 0, this.notice});
  final bool busy;
  final int done;
  final int total;
  final DocNotice? notice;

  /// `Preparing page 2 of 3…` data (total 0 = still laying out).
  bool get hasProgress => busy && total > 0;

  @override
  List<Object?> get props => [busy, done, total, notice];
}

/// View-model of a share bar: busy / progress while the PDF is built, toasts.
class DocumentCubit extends Cubit<DocumentState> {
  DocumentCubit(this._service) : super(const DocumentState());
  final DocumentService _service;
  int _n = 0;

  DocNotice _say(String text, {bool error = false}) => DocNotice(++_n, text, error: error);

  void _progress(int done, int total) {
    if (!isClosed) emit(DocumentState(busy: true, done: done, total: total, notice: state.notice));
  }

  /// PDF: build the model lazily (inside the busy state), render, save / share.
  Future<void> pdf(FutureOr<DocModel> Function() model) async {
    if (state.busy) return;
    emit(DocumentState(busy: true, notice: state.notice));
    try {
      final m = await model();
      final o = await _service.sharePdf(m, onProgress: _progress);
      if (isClosed) return;
      emit(DocumentState(notice: switch (o) {
        SaveOutcome.failed => _say('Could not save the PDF', error: true),
        SaveOutcome.cancel => state.notice,
        _ => _say('PDF ready'),
      }));
    } catch (_) {
      if (!isClosed) emit(DocumentState(notice: _say('Could not create PDF', error: true)));
    }
  }

  Future<void> print(FutureOr<DocModel> Function() model) async {
    if (state.busy) return;
    emit(DocumentState(busy: true, notice: state.notice));
    try {
      final m = await model();
      await _service.printDoc(m, onProgress: _progress); // false = Cancel in the dialog, not an error
      if (!isClosed) emit(DocumentState(notice: state.notice));
    } catch (_) {
      if (!isClosed) emit(DocumentState(notice: _say('Could not create PDF', error: true)));
    }
  }
}
