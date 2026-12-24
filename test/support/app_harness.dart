import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show Scaffold;
import 'package:sitepay/app.dart';
import 'package:sitepay/app_router.dart';
import 'package:sitepay/core/l10n/l10n_registry.dart';
import 'package:sitepay/core/state/crash_cubit.dart';
import 'package:sitepay/features/attendance/view/daily_prompt.dart' show DailyPromptHost;
import 'package:sitepay/core/storage/key_value_store.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/platform/install_service.dart';

import 'fakes.dart';
import 'golden_support.dart';

/// Everything a widget test needs about the running app.
class Harness {
  Harness(this.deps, this.files, this.clipboard, this.crash);
  final AppDependencies deps;
  final FakeFiles files;
  final FakeClipboard clipboard;
  final CrashCubit crash;
  MemoryKeyValueStore get store => deps.store as MemoryKeyValueStore;
  SitePayRepository get repo => deps.repository;
}

/// Opens the app on an in-memory store.
///
/// * [seeded] – the ST dataset (`test/fixtures/st_state.json`), else empty
/// * [setupDone] – marks the first-run tour as done (else `/setup` opens)
/// * [raw] – put this exact text in `sitepay_v1` (corrupt-data tests)
Future<Harness> pumpApp(
  WidgetTester tester, {
  bool seeded = true,
  bool setupDone = true,
  String location = '/',
  String? raw,
  Map<String, String> extra = const {},
  Size size = const Size(390, 844),
  InstallService? install,
  bool dailyPrompt = false,
}) async {
  registerFeatureL10n();
  freezeWorld();
  await tester.pumpWidget(const SizedBox());
  tester.view.physicalSize = size * 1.0;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final store = MemoryKeyValueStore();
  if (raw != null) {
    await store.setString('sitepay_v1', raw);
  } else if (seeded) {
    await store.setString('sitepay_v1', File('test/fixtures/st_state.json').readAsStringSync());
  }
  if (setupDone) await store.setString('sitepay_setup_done', '1');
  for (final e in extra.entries) {
    await store.setString(e.key, e.value);
  }
  final repo = await SitePayRepository.open(store, debounce: Duration.zero);
  DailyPromptHost.debugReset();
  if (!dailyPrompt) await repo.markPromptSeen();
  final files = FakeFiles();
  final clip = FakeClipboard();
  final deps = AppDependencies(store: store, repository: repo, files: files, clipboard: clip, share: FakeShare(), deviceLanguage: 'en', install: install);
  final crash = CrashCubit();
  await tester.pumpWidget(SitePayApp(deps: deps, crash: crash, router: null));
  await tester.pumpAndSettle();
  if (location != '/') {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }
  return Harness(deps, files, clip, crash);
}

/// Opens the app with a router that starts at [location] (deep link).
Future<Harness> pumpDeepLink(WidgetTester tester, String location, {bool seeded = true, bool setupDone = true, String? raw, Size size = const Size(390, 844), bool dailyPrompt = false}) async {
  registerFeatureL10n();
  freezeWorld();
  await tester.pumpWidget(const SizedBox());
  tester.view.physicalSize = size * 1.0;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final store = MemoryKeyValueStore();
  if (raw != null) {
    await store.setString('sitepay_v1', raw);
  } else if (seeded) {
    await store.setString('sitepay_v1', File('test/fixtures/st_state.json').readAsStringSync());
  }
  if (setupDone) await store.setString('sitepay_setup_done', '1');
  final repo = await SitePayRepository.open(store, debounce: Duration.zero);
  DailyPromptHost.debugReset();
  if (!dailyPrompt) await repo.markPromptSeen();
  final files = FakeFiles();
  final clip = FakeClipboard();
  final deps = AppDependencies(store: store, repository: repo, files: files, clipboard: clip, share: FakeShare(), deviceLanguage: 'en');
  final refresh = RepositoryRefresh(repo);
  addTearDown(refresh.dispose);
  final crash = CrashCubit();
  await tester.pumpWidget(SitePayApp(deps: deps, crash: crash, router: buildRouter(initialLocation: location, refreshListenable: refresh)));
  await tester.pumpAndSettle();
  return Harness(deps, files, clip, crash);
}
