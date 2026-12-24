import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app_router.dart';
import 'core/constants/storage_keys.dart';
import 'core/l10n/locale_cubit.dart';
import 'core/routing/routes.dart';
import 'core/routing/tab_history.dart';
import 'core/state/app_state_cubit.dart';
import 'core/state/app_update_cubit.dart';
import 'core/state/crash_cubit.dart';
import 'core/state/gate_cubit.dart';
import 'core/state/nav_badges_cubit.dart';
import 'core/state/save_status_cubit.dart';
import 'core/state/theme_cubit.dart';
import 'core/storage/key_value_store.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_error_screen.dart';
import 'core/widgets/update_banner.dart';
import 'data/repositories/sitepay_repository.dart';
import 'platform/backup_service.dart';
import 'platform/clipboard_service.dart';
import 'platform/file_service.dart';
import 'platform/install_service.dart';
import 'platform/print_service.dart';
import 'features/reports/documents/document_service.dart';
import 'platform/share_service.dart';
import 'platform/update_service.dart';

/// Everything the app needs, created once in `main()` (constructor injection;
/// views get these via `RepositoryProvider` / `BlocProvider`, never globals).
class AppDependencies {
  AppDependencies({
    required this.store,
    required this.repository,
    required this.files,
    required this.clipboard,
    required this.share,
    required this.deviceLanguage,
    InstallService? install,
    UpdateService? update,
    PrintService? printer,
  })  : backup = BackupService(repository, files, clipboard),
        install = install ?? const NoInstallService(),
        update = update ?? const NoUpdateService(),
        documents = DocumentService(files: files, printer: printer ?? const PlatformPrintService());

  final KeyValueStore store;
  final SitePayRepository repository;
  final FileService files;
  final ClipboardService clipboard;
  final ShareService share;
  final BackupService backup;
  final InstallService install;
  final UpdateService update;

  /// Formal documents (PDF / print) – see `features/reports/documents`.
  final DocumentService documents;
  final String deviceLanguage;
}

class SitePayApp extends StatefulWidget {
  const SitePayApp({super.key, required this.deps, this.router, this.crash});
  final AppDependencies deps;

  /// Override in tests.
  final GoRouter? router;

  /// Share the crash cubit with `main()` (which installs the global handlers).
  final CrashCubit? crash;

  @override
  State<SitePayApp> createState() => _SitePayAppState();
}

/// Only lifecycle plumbing lives here: the router, the cubits that must exist
/// before the first frame (tab history, crash) and the "flush pending writes
/// when the app leaves the foreground" observer. UI state is Bloc-only.
class _SitePayAppState extends State<SitePayApp> with WidgetsBindingObserver {
  late final RepositoryRefresh _refresh = RepositoryRefresh(widget.deps.repository);
  late final GoRouter _router = widget.router ?? buildRouter(refreshListenable: _refresh);
  final TabHistoryCubit _tabs = TabHistoryCubit();
  late final CrashCubit _crash = widget.crash ?? CrashCubit();

  void _onLocation() {
    final uri = _router.routeInformationProvider.value.uri;
    _tabs.onLocation(uri.path);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _router.routerDelegate.addListener(_onLocation);
    _onLocation();
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_onLocation);
    WidgetsBinding.instance.removeObserver(this);
    _tabs.close();
    if (widget.crash == null) _crash.close();
    _refresh.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      widget.deps.repository.flush();
    }
  }

  Future<void> _reset(BuildContext context) async {
    final d = widget.deps;
    final raw = d.repository.rawStored;
    if (raw.isNotEmpty) await d.store.setString(StorageKeys.corrupt, raw);
    await d.repository.eraseAll();
    _crash.dismiss();
    _router.go(Routes.setup);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.deps;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<SitePayRepository>.value(value: d.repository),
        RepositoryProvider<KeyValueStore>.value(value: d.store),
        RepositoryProvider<FileService>.value(value: d.files),
        RepositoryProvider<ClipboardService>.value(value: d.clipboard),
        RepositoryProvider<ShareService>.value(value: d.share),
        RepositoryProvider<BackupService>.value(value: d.backup),
        RepositoryProvider<InstallService>.value(value: d.install),
        RepositoryProvider<UpdateService>.value(value: d.update),
        RepositoryProvider<DocumentService>.value(value: d.documents),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<LocaleCubit>(create: (_) => LocaleCubit(d.store, deviceLanguage: d.deviceLanguage)),
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit(d.store)),
          BlocProvider<AppStateCubit>(create: (_) => AppStateCubit(d.repository)),
          BlocProvider<SaveStatusCubit>(create: (_) => SaveStatusCubit(d.repository)),
          BlocProvider<NavBadgesCubit>(create: (_) => NavBadgesCubit(d.repository)),
          BlocProvider<AppUpdateCubit>(create: (_) => AppUpdateCubit(d.update)),
          BlocProvider<CorruptGateCubit>(create: (_) => CorruptGateCubit()),
          BlocProvider<TabHistoryCubit>.value(value: _tabs),
          BlocProvider<CrashCubit>.value(value: _crash),
        ],
        child: Builder(
          builder: (context) {
            final mode = context.watch<ThemeCubit>().state;
            final lang = context.watch<LocaleCubit>().state;
            return MaterialApp.router(
              title: 'SitePay',
              debugShowCheckedModeBanner: false,
              themeMode: mode,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              locale: Locale(lang.name),
              supportedLocales: const [Locale('en'), Locale('ml')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              scrollBehavior: const _AppScrollBehavior(),
              routerConfig: _router,
              builder: (context, child) => BlocBuilder<CrashCubit, CrashState>(
                builder: (context, crash) => crash.crashed
                    ? AppErrorScreen(onReset: () => _reset(context))
                    : Stack(children: [Positioned.fill(child: child ?? const SizedBox.shrink()), const UpdateBanner()]),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Mouse / trackpad drag scrolling too (web & desktop).
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();
  @override
  Set<PointerDeviceKind> get dragDevices => {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad, PointerDeviceKind.stylus};
}
