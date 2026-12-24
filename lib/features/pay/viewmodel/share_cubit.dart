import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import '../pay_documents.dart';

/// A one-shot message for the view to toast (English i18n key).
class ShareNotice extends Equatable {
  const ShareNotice(this.id, this.text, {this.error = false});
  final int id;
  final String text;
  final bool error;
  @override
  List<Object?> get props => [id, text, error];
}

class ShareState extends Equatable {
  const ShareState({this.busy = false, this.notice});
  final bool busy;
  final ShareNotice? notice;
  @override
  List<Object?> get props => [busy, notice];
}

/// Copy / WhatsApp / PDF of a receipt, report or statement. Texts come from
/// `pay_documents.dart`; PDF rendering is a Reports-agent hook.
class ShareCubit extends Cubit<ShareState> {
  ShareCubit(this._clipboard, this._share) : super(const ShareState());

  final ClipboardService _clipboard;
  final ShareService _share;
  int _n = 0;

  void _say(String text, {bool error = false, bool busy = false}) => emit(
    ShareState(
      busy: busy,
      notice: ShareNotice(++_n, text, error: error),
    ),
  );

  Future<void> copy(String text) async {
    final ok = await _clipboard.copy(text);
    ok ? _say('Copied') : _say('Could not copy. Select the text and copy it yourself.', error: true);
  }

  Future<void> whatsApp(String text) async {
    final ok = await _share.whatsApp(text);
    if (!ok) _say('Could not open WhatsApp.', error: true);
  }

  /// Runs a PDF hook ([hook] null = not installed: nothing happens).
  Future<void> pdf<T>(PayPdfHook<T>? hook, T data) async {
    if (hook == null) return;
    emit(ShareState(busy: true, notice: state.notice));
    try {
      await hook(data);
      emit(ShareState(notice: state.notice));
    } catch (_) {
      _say('Could not create PDF', error: true);
    }
  }
}
