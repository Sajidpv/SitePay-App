import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../core/constants/storage_keys.dart';
import 'install_service.dart';

InstallService createPlatformInstallService() => WebInstallService();

/// PWA install glue. `web/index.html` stores the early `beforeinstallprompt`
/// event in `window.__installEvt` (it can fire before Flutter has started).
class WebInstallService implements InstallService {
  WebInstallService() {
    web.window.addEventListener(
      'beforeinstallprompt',
      ((web.Event e) {
        e.preventDefault();
        web.window.setProperty('__installEvt'.toJS, e as JSObject);
        _changes.add(null);
      }).toJS,
    );
    web.window.addEventListener(
      'appinstalled',
      ((web.Event e) {
        try {
          web.window.localStorage.setItem(StorageKeys.installed, '1');
        } catch (_) {}
        web.window.setProperty('__installEvt'.toJS, null);
        _changes.add(null);
      }).toJS,
    );
  }

  final StreamController<void> _changes = StreamController<void>.broadcast();

  JSObject? get _evt {
    final v = web.window.getProperty<JSAny?>('__installEvt'.toJS);
    return v.isDefinedAndNotNull ? v as JSObject : null;
  }

  @override
  bool get supported => true;

  @override
  bool get isStandalone {
    try {
      if (web.window.matchMedia('(display-mode: standalone)').matches) return true;
      final nav = web.window.navigator as JSObject;
      return nav.getProperty<JSAny?>('standalone'.toJS)?.dartify() == true;
    } catch (_) {
      return false;
    }
  }

  @override
  bool get isIOS {
    final ua = web.window.navigator.userAgent.toLowerCase();
    return ua.contains('iphone') || ua.contains('ipad') || ua.contains('ipod') || (web.window.navigator.platform == 'MacIntel' && web.window.navigator.maxTouchPoints > 1);
  }

  @override
  bool get canPrompt => _evt != null;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<bool> prompt() async {
    final e = _evt;
    if (e == null) return false;
    try {
      e.callMethod<JSAny?>('prompt'.toJS);
      final choice = await e.getProperty<JSPromise<JSObject>>('userChoice'.toJS).toDart;
      web.window.setProperty('__installEvt'.toJS, null);
      _changes.add(null);
      return choice.getProperty<JSString>('outcome'.toJS).toDart == 'accepted';
    } catch (_) {
      return false;
    }
  }
}
