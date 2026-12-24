import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';

import 'app.dart';
import 'core/l10n/l10n_registry.dart';
import 'core/state/crash_cubit.dart';
import 'core/storage/key_value_store.dart';
import 'data/repositories/sitepay_repository.dart';
import 'features/reports/documents/document_hooks.dart';
import 'platform/clipboard_service.dart';
import 'platform/file_service.dart';
import 'platform/install_service.dart';
import 'platform/share_service.dart';
import 'platform/update_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Clean URLs on the web (/sites/abc instead of /#/sites/abc). Needs the SPA
  // fallback of web/.htaccess. No-op on Android / iOS.
  // Preview builds (e.g. inside a claude.ai artifact frame) use hash URLs: --dart-define=HASH_URL=true
  if (!const bool.fromEnvironment('HASH_URL')) usePathUrlStrategy();
  // context.push() updates the browser URL too.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  final crash = CrashCubit();
  CrashCubit.installGlobalHandlers(crash);
  registerFeatureL10n();
  final store = await openKeyValueStore();
  final repo = await SitePayRepository.open(store);
  final deps = AppDependencies(
    store: store,
    repository: repo,
    files: createFileService(),
    clipboard: const SystemClipboardService(),
    share: const PlatformShareService(),
    install: createInstallService(),
    update: createUpdateService(),
    deviceLanguage: ui.PlatformDispatcher.instance.locale.languageCode,
  );
  // formal documents: the PDF / print buttons of estimates, receipts, reports …
  DocumentHooks.install(deps.documents, deps.repository);
  runApp(SitePayApp(crash: crash, deps: deps));
  if (kIsWeb) debugPrint('SitePay started');
}
