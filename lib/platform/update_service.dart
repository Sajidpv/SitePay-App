/// "New version available" (web service worker updates), hidden behind an interface.
///
/// * Web: `web/index.html` registers `sitepay_sw.js` after the first frame and exposes
///   `window.__spSW`; a waiting worker means a new build is ready (`update_service_web.dart`).
/// * Android / iOS apps and the VM: nothing to update from inside the app → [NoUpdateService].
library;

import 'update_service_stub.dart' if (dart.library.js_interop) 'update_service_web.dart' as impl;

abstract class UpdateService {
  /// Emits `true` when a new build waits to be activated.
  Stream<bool> get updateReady;

  /// A new build is waiting right now (the event may have fired before the app listened).
  bool get isUpdateReady;

  /// Activate the waiting build and reload the page.
  void applyUpdate();

  /// Ask the browser to look for a new build now.
  void checkNow();
}

UpdateService createUpdateService() => impl.createPlatformUpdateService();

/// Mobile and tests.
class NoUpdateService implements UpdateService {
  const NoUpdateService();
  @override
  Stream<bool> get updateReady => const Stream.empty();
  @override
  bool get isUpdateReady => false;
  @override
  void applyUpdate() {}
  @override
  void checkNow() {}
}
