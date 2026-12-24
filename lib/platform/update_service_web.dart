import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'update_service.dart';

UpdateService createPlatformUpdateService() => WebUpdateService();

/// Talks to `window.__spSW` (defined in `web/index.html`).
class WebUpdateService implements UpdateService {
  WebUpdateService() {
    final sw = _sw;
    if (sw != null) {
      sw.callMethod<JSAny?>('on'.toJS, ((JSBoolean waiting) => _ctrl.add(waiting.toDart)).toJS);
    }
  }

  final StreamController<bool> _ctrl = StreamController<bool>.broadcast();

  JSObject? get _sw {
    final v = web.window.getProperty<JSAny?>('__spSW'.toJS);
    return v.isDefinedAndNotNull ? v as JSObject : null;
  }

  @override
  Stream<bool> get updateReady => _ctrl.stream;

  @override
  bool get isUpdateReady => _sw?.getProperty<JSAny?>('waiting'.toJS)?.dartify() == true;

  @override
  void applyUpdate() {
    final sw = _sw;
    if (sw == null) {
      web.window.location.reload();
      return;
    }
    sw.callMethod<JSAny?>('apply'.toJS);
  }

  @override
  void checkNow() => _sw?.callMethod<JSAny?>('check'.toJS);
}
