/// "Install SitePay" (PWA) support, hidden behind an interface.
///
/// * Web: captures Chrome's `beforeinstallprompt`, detects iOS Safari and
///   standalone mode, listens for `appinstalled` (`install_service_web.dart`).
/// * Android / iOS apps and the VM: [supported] is false → no banner.
library;

import 'install_service_stub.dart'
    if (dart.library.js_interop) 'install_service_web.dart' as impl;

abstract class InstallService {
  /// Only the web build can be "installed".
  bool get supported;

  /// Already running as an installed app (display-mode: standalone / iOS home-screen app).
  bool get isStandalone;

  /// iPhone / iPad (Safari has no install prompt: show the 3 manual steps).
  bool get isIOS;

  /// The browser handed us an install prompt we can trigger with [prompt].
  bool get canPrompt;

  /// Fires when [canPrompt] / installed state changes.
  Stream<void> get changes;

  /// Show the browser's install dialog. `true` = accepted.
  Future<bool> prompt();
}

InstallService createInstallService() => impl.createPlatformInstallService();

/// For tests and non-web platforms.
class NoInstallService implements InstallService {
  const NoInstallService();
  @override
  bool get supported => false;
  @override
  bool get isStandalone => false;
  @override
  bool get isIOS => false;
  @override
  bool get canPrompt => false;
  @override
  Stream<void> get changes => const Stream.empty();
  @override
  Future<bool> prompt() async => false;
}
