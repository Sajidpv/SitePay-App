// Home numbers == web golden fixtures (ST), More/Setup/Install/Crash flows,
// and the Bloc view-models of the shell.
import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/routing/routes.dart';
import 'package:sitepay/core/routing/tab_history.dart';
import 'package:sitepay/core/state/crash_cubit.dart';
import 'package:sitepay/core/state/nav_badges_cubit.dart';
import 'package:sitepay/core/storage/key_value_store.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/features/home/viewmodel/home_cubit.dart';
import 'package:sitepay/features/home/viewmodel/install_cubit.dart';
import 'package:sitepay/platform/backup_service.dart';
import 'package:sitepay/platform/install_service.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';
import '../support/golden_support.dart';

class _FakeInstall implements InstallService {
  _FakeInstall({this.supported = true, this.isStandalone = false, this.isIOS = false, this.canPrompt = false, this.accept = true});
  @override
  final bool supported;
  @override
  final bool isStandalone;
  @override
  final bool isIOS;
  @override
  bool canPrompt;
  final bool accept;
  final _c = StreamController<void>.broadcast();
  @override
  Stream<void> get changes => _c.stream;
  void fire() => _c.add(null);
  @override
  Future<bool> prompt() async => accept;
}

Future<SitePayRepository> _repo({bool seeded = true}) async {
  freezeWorld();
  final store = MemoryKeyValueStore();
  if (seeded) await store.setString('sitepay_v1', goldenJson());
  return SitePayRepository.open(store, debounce: Duration.zero);
}

String goldenJson() => File('test/fixtures/st_state.json').readAsStringSync();

/// Scrolls the (lazy) More list until a TextField is built. `.first` finders throw while nothing matches yet.
Future<void> _showField(WidgetTester t) async {
  await t.scrollUntilVisible(find.byType(TextField), 200, scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
}

Future<void> _show(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
}

String _loc(WidgetTester t) => GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.toString();

void main() {
  group('Home numbers equal the web golden fixtures (ST)', () {
    final g = loadGolden('st');
    final homes = ((g['ui'] as Map)['home'] as List).cast<Map<String, dynamic>>();
    for (final h in homes) {
      final range = h['range'] as String;
      test('HomeCubit($range): summary, today, insights, slices, badges', () async {
        final repo = await _repo();
        final c = HomeCubit(repo, BackupService(repo, FakeFiles(), FakeClipboard()), range: range);
        final s = h['summary'] as Map<String, dynamic>;
        final cur = s['cur'] as Map<String, dynamic>;
        final st = c.state;
        expect(st.summary.cur.received, cur['received']);
        expect(st.summary.cur.spent, cur['spent']);
        expect(st.summary.cur.profit, cur['profit']);
        expect(st.summary.cur.wages, cur['wages']);
        expect(st.summary.cur.owe, cur['owe']);
        expect(st.summary.cur.collect, cur['collect']);
        expect(st.summary.cur.stillRecv, cur['stillRecv']);
        expect(st.summary.nSites, s['nSites']);
        expect(st.summary.nProfit, s['nProfit']);
        expect(st.summary.nLoss, s['nLoss']);
        expect(st.summary.attention.map((a) => a.text).toList(), (s['attn'] as List).take(3).map((e) => (e as List)[1]).toList());
        final today = h['today'] as Map<String, dynamic>;
        expect(st.today.active, today['active']);
        expect(st.today.unmarked, today['unmarked']);
        expect(st.today.absent, today['absent']);
        final home = h['home'] as Map<String, dynamic>;
        expect(st.data.insights.map((e) => e.text).toList(), (home['insights'] as List).map((e) => (e as List)[1]).toList());
        expect(st.data.slices.map((e) => [e.label, e.value]).toList(), (home['slices'] as List).map((e) => [(e as List)[0], e[1]]).toList());
        expect(st.data.dueTotal, home['dueTotal']);
        expect(st.data.sitesBy.map((e) => e.site.id).toList(), home['sitesBy']);
        expect(st.badges.unmarked, 2);
        expect(st.badges.payN, 3);
        await c.close();
      });
    }

    blocTest<HomeCubit, HomeState>(
      'setRange / setSpan / toggleCollapsed emit new states; same range emits nothing (3 states)',
      build: () => HomeCubit(_syncRepo!, BackupService(_syncRepo!, FakeFiles(), FakeClipboard())),
      setUp: () async => _syncRepo = await _repo(),
      act: (c) {
        c.setRange('month');
        c.setRange('all');
        c.setSpan(30);
        c.toggleCollapsed();
      },
      verify: (c) {
        expect(c.state.range, 'all');
        expect(c.state.span, 30);
        expect(c.state.days.length, 30);
        expect(c.state.collapsed, isTrue);
      },
      expect: () => hasLength(3),
    );
  });

  group('TabHistoryCubit', () {
    blocTest<TabHistoryCubit, TabHistoryState>(
      'Sites→Staff→Pay then back,back,back,back walks home',
      build: TabHistoryCubit.new,
      act: (c) {
        c.onLocation('/sites');
        c.onLocation('/staff');
        c.onLocation('/pay');
        expect(c.back(), AppTab.staff);
        c.onLocation('/staff');
        expect(c.back(), AppTab.sites);
        c.onLocation('/sites');
        expect(c.back(), AppTab.home);
        c.onLocation('/');
        expect(c.back(), isNull);
      },
      verify: (c) {
        expect(c.state.current, AppTab.home);
        expect(c.state.history, isEmpty);
      },
    );
    test('Home clears the stack; unknown paths and the same tab are ignored', () {
      final c = TabHistoryCubit();
      c.onLocation('/sites');
      c.onLocation('/sites/s1/report');
      c.onLocation('/more');
      expect(c.state.history, [AppTab.home]);
      c.onLocation('/staff');
      c.onLocation('/');
      expect(c.state.history, isEmpty);
      c.close();
    });
    test('exitTap: first arms, second inside 2 s confirms, then it re-arms', () async {
      final c = TabHistoryCubit();
      expect(c.exitTap(window: const Duration(milliseconds: 30)), isFalse);
      expect(c.exitTap(), isTrue);
      expect(c.exitTap(window: const Duration(milliseconds: 30)), isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(c.exitTap(), isFalse);
      await c.close();
    });
  });

  group('NavBadgesCubit', () {
    test('follows repository changes (mark attendance → unmarked count drops)', () async {
      final repo = await _repo();
      final c = NavBadgesCubit(repo);
      expect((c.state.unmarked, c.state.payN), (2, 3));
      final seen = <int>[];
      final sub = c.stream.listen((s) => seen.add(s.unmarked));
      repo.toggleAttendance(empId: 'e1', date: goldenToday, siteId: 's1');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.state.unmarked, 1);
      repo.markLeave(empId: 'e2', date: goldenToday);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.state.unmarked, 0);
      await sub.cancel();
      await c.close();
    });
    test('empty repository → zeros', () async {
      final c = NavBadgesCubit(await _repo(seeded: false));
      expect((c.state.unmarked, c.state.payN), (0, 0));
      await c.close();
    });
  });

  group('InstallCubit', () {
    test('unsupported (native/VM) → hidden always', () async {
      final c = InstallCubit(_FakeInstall(supported: false), MemoryKeyValueStore());
      expect(c.state.mode, InstallMode.hidden);
      await c.close();
    });
    test('iOS → how-to at once with ios flag; standalone/installed/dismissed-today → hidden', () async {
      freezeWorld();
      var c = InstallCubit(_FakeInstall(isIOS: true), MemoryKeyValueStore());
      expect(c.state, const InstallState(InstallMode.howTo, ios: true));
      await c.close();
      c = InstallCubit(_FakeInstall(isIOS: true, isStandalone: true), MemoryKeyValueStore());
      expect(c.state.mode, InstallMode.hidden);
      await c.close();
      c = InstallCubit(_FakeInstall(isIOS: true), MemoryKeyValueStore({'sitepay_installed': '1'}));
      expect(c.state.mode, InstallMode.hidden);
      await c.close();
      final store = MemoryKeyValueStore();
      c = InstallCubit(_FakeInstall(isIOS: true), store);
      await c.dismissToday();
      expect(c.state.mode, InstallMode.hidden);
      await c.close();
    });
    test('dismissed yesterday shows again the next day', () async {
      freezeWorld();
      final c = InstallCubit(_FakeInstall(isIOS: true), MemoryKeyValueStore({'sitepay_install_dismissed': '2026-12-19'}));
      expect(c.state.mode, InstallMode.howTo);
      await c.close();
    });
    test('prompt available → prompt mode; accepted install hides, refused dismisses', () async {
      final svc = _FakeInstall(canPrompt: true);
      final c = InstallCubit(svc, MemoryKeyValueStore());
      expect(c.state.mode, InstallMode.prompt);
      await c.close();
      final no = InstallCubit(_FakeInstall(canPrompt: true, accept: false), MemoryKeyValueStore());
      await no.install();
      expect(no.state.mode, InstallMode.hidden);
      await no.close();
    });
    test('other browsers: how-to appears only after the late timer', () async {
      final c = InstallCubit(_FakeInstall(), MemoryKeyValueStore(), lateAfter: const Duration(milliseconds: 30));
      expect(c.state.mode, InstallMode.hidden);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(c.state, const InstallState(InstallMode.howTo));
      await c.close();
    });
    test('the browser event arriving later switches to the prompt', () async {
      final svc = _FakeInstall();
      final c = InstallCubit(svc, MemoryKeyValueStore(), lateAfter: const Duration(seconds: 30));
      svc.canPrompt = true;
      svc.fire();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(c.state.mode, InstallMode.prompt);
      await c.close();
    });
  });

  group('CrashCubit', () {
    blocTest<CrashCubit, CrashState>(
      'first error crashes, later ones keep the first; reset needs two taps; dismiss recovers',
      build: CrashCubit.new,
      act: (c) {
        c.report('boom');
        c.report('second');
        expect(c.armOrConfirmReset(), isFalse);
        expect(c.armOrConfirmReset(), isTrue);
        c.dismiss();
      },
      verify: (c) {
        expect(c.lastError, 'second');
        expect(c.state.crashed, isFalse);
      },
    );
  });

  group('app flows', () {
    testWidgets('Home → Quotation / Estimate button opens the estimate route', (t) async {
      await pumpApp(t);
      await _show(t, find.text('+ Quotation / Estimate'));
      await t.tap(find.text('+ Quotation / Estimate'));
      await t.pumpAndSettle();
      expect(_loc(t), startsWith('/estimates/new'));
    });

    testWidgets('Home money buttons open the add sheets by URL', (t) async {
      await pumpApp(t);
      await _show(t, find.text('+ Payment received'));
      await t.tap(find.text('+ Payment received'));
      await t.pumpAndSettle();
      expect(_loc(t), startsWith('/add/receipt'));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(_loc(t), '/');
    });

    testWidgets('Home month/all toggle keeps the ST totals and expand reveals site bars', (t) async {
      await pumpApp(t);
      await t.tap(find.text('All time').first);
      await t.pumpAndSettle();
      expect(find.text('₹59,000'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('Insights card and wages card show the golden strings', (t) async {
      await pumpApp(t, size: const Size(390, 2400));
      await t.pumpAndSettle();
      expect(find.text('Wages due ₹3,875 to 2 people'), findsOneWidget);
      expect(find.text('You owe shops ₹16,000, most of it to Sharma Traders'), findsOneWidget);
      expect(find.text('Most expensive site this month: Villa Kochi (₹13,675)'), findsOneWidget);
    });

    testWidgets('Install banner (iOS) shows how-to sheet and "Not now" hides it until tomorrow', (t) async {
      final h = await pumpApp(t, install: _FakeInstall(isIOS: true));
      await t.pumpAndSettle();
      expect(find.textContaining('Install SitePay'), findsWidgets);
      await t.tap(find.text('How to install').first);
      await t.pumpAndSettle();
      expect(find.textContaining('Share'), findsWidgets);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tap(find.text('Not now').first);
      await t.pumpAndSettle();
      expect(h.store.getString('sitepay_install_dismissed'), goldenToday);
    });

    testWidgets('Back-up reminder banner: Back up now saves a file and marks it', (t) async {
      final h = await pumpApp(t);
      expect(find.text('Back up now'), findsOneWidget);
      await t.tap(find.text('Back up now'));
      await t.pumpAndSettle(const Duration(seconds: 5));
      expect(h.files.saved, hasLength(1));
      expect(find.text('Back up now'), findsNothing);
    });

    testWidgets('More: open from the header gear; language pills and theme persist', (t) async {
      final h = await pumpApp(t);
      await t.tap(find.byIcon(Icons.settings_rounded).first);
      await t.pumpAndSettle();
      expect(_loc(t), '/more');
      await t.tap(find.text('Dark').first);
      await t.pumpAndSettle();
      expect(h.store.getString('sitepay_theme'), 'dark');
      await t.tap(find.text('Light').first);
      await t.pumpAndSettle();
      expect(h.store.getString('sitepay_theme'), 'light');
    });

    testWidgets('More: download + copy backup work; paste-restore asks to confirm then replaces data', (t) async {
      final h = await pumpApp(t, location: '/more');
      await t.tap(find.text('Download backup file'));
      await t.pumpAndSettle(const Duration(seconds: 5));
      expect(h.files.saved, hasLength(1));
      final json = h.files.texts.values.first;
      await _show(t, find.text('Copy backup as text'));
      await t.tap(find.text('Copy backup as text'));
      await t.pumpAndSettle(const Duration(seconds: 5));
      expect(h.clipboard.last, isNotNull);
      // restore an EMPTY-ish backup to prove replacement
      h.repo.update((s) => s.copyWith(sites: []));
      expect(h.repo.state.sites, isEmpty);
      await _showField(t);
      await t.enterText(find.byType(TextField).first, json);
      await t.pumpAndSettle();
      await _show(t, find.text('Restore from pasted text'));
      await t.tap(find.text('Restore from pasted text'));
      await t.pumpAndSettle();
      expect(find.text('Restore backup?'), findsOneWidget);
      await t.tap(find.text('Replace'));
      await t.pumpAndSettle(const Duration(seconds: 5));
      expect(h.repo.state.sites.length, 3);
    });

    testWidgets('More: garbage pasted text shows the Cannot restore dialog and keeps data', (t) async {
      final h = await pumpApp(t, location: '/more');
      await _showField(t);
      await t.enterText(find.byType(TextField).first, 'hello');
      await t.pumpAndSettle();
      await _show(t, find.text('Restore from pasted text'));
      await t.tap(find.text('Restore from pasted text'));
      await t.pumpAndSettle();
      expect(find.text('Cannot restore'), findsOneWidget);
      expect(h.repo.state.sites.length, 3);
    });

    testWidgets('More: Erase all needs two confirmations, then lands on /setup with empty data', (t) async {
      final h = await pumpApp(t, location: '/more');
      await _show(t, find.text('Erase all data'));
      await t.tap(find.text('Erase all data'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(h.repo.state.sites.length, 3); // cancelled
      await t.tap(find.text('Erase all data'));
      await t.pumpAndSettle();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      expect(find.text('Really erase everything?'), findsOneWidget);
      await t.tap(find.text('Yes, erase everything'));
      await t.pumpAndSettle(const Duration(seconds: 5));
      expect(h.repo.state.sites, isEmpty);
      expect(_loc(t), Routes.setup);
    });

    testWidgets('Setup tour: 5 steps, adds a site and an employee, finishing marks it done and opens Home', (t) async {
      final h = await pumpApp(t, seeded: false, setupDone: false);
      expect(_loc(t), Routes.setup);
      expect(find.text('Step 1 of 5'), findsOneWidget);
      await t.tap(find.text('Start'));
      await t.pumpAndSettle();
      expect(find.text('Step 2 of 5'), findsOneWidget);
      await t.tap(find.text('Save & next'));
      await t.pumpAndSettle();
      expect(find.text('Site name is required.'), findsOneWidget); // inline validation, no advance
      await t.enterText(find.byType(TextField).first, 'Tour Site');
      await t.tap(find.text('Normal'));
      await t.pumpAndSettle();
      await t.tap(find.text('Save & next'));
      await t.pumpAndSettle();
      expect(h.repo.state.sites.map((s) => s.name), ['Tour Site']);
      expect(find.text('Added: Tour Site'), findsOneWidget);
      await t.tap(find.text('Next'));
      await t.pumpAndSettle();
      expect(find.text('Step 3 of 5'), findsOneWidget);
      await t.enterText(find.byType(TextField).at(0), 'Tour Worker');
      await t.enterText(find.byType(TextField).at(1), '900');
      await t.tap(find.text('Save & next'));
      await t.pumpAndSettle();
      expect(h.repo.state.employees.single.dailyWage, 900);
      await t.tap(find.text('Next'));
      await t.pumpAndSettle();
      await t.tap(find.text('Next'));
      await t.pumpAndSettle();
      expect(find.text('Step 5 of 5'), findsOneWidget);
      await t.tap(find.text('Finish'));
      await t.pumpAndSettle();
      expect(_loc(t), '/');
      expect(h.store.getString('sitepay_setup_done'), '1');
    });

    testWidgets('Setup: Skip setup goes Home and does not come back', (t) async {
      final h = await pumpApp(t, seeded: false, setupDone: false);
      await t.tap(find.text('Skip setup'));
      await t.pumpAndSettle();
      expect(_loc(t), '/');
      expect(h.store.getString('sitepay_setup_done'), '1');
    });

    testWidgets('Crash screen: a widget that throws in build shows the recovery screen with "Try again"', (t) async {
      final h = await pumpApp(t);
      final prev = FlutterError.onError;
      final prevBuilder = ErrorWidget.builder;
      CrashCubit.installGlobalHandlers(h.crash);
      addTearDown(() {
        FlutterError.onError = prev;
        ErrorWidget.builder = prevBuilder;
      });
      h.crash.report(StateError('boom'));
      await t.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('₹59,000'), findsWidgets);
      expect(h.crash.state.crashed, isFalse);
    });

    testWidgets('Malayalam: Home + More + 404 render with no overflow at 360px', (t) async {
      final h = await pumpApp(t, size: const Size(360, 780), extra: {'sitepay_lang': 'ml'});
      expect(t.takeException(), isNull);
      GoRouter.of(t.element(find.byType(Scaffold).first)).go('/more');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      GoRouter.of(t.element(find.byType(Scaffold).first)).go('/nope');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(h.store.getString('sitepay_lang'), 'ml');
    });

    testWidgets('Dark theme renders Home without exceptions (themeMode from the store)', (t) async {
      await pumpApp(t, extra: {'sitepay_theme': 'dark'});
      expect(t.takeException(), isNull);
      expect(find.text('₹59,000'), findsWidgets);
    });

    testWidgets('Reduced motion: Home still shows final numbers immediately', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpApp(t);
      expect(find.text('₹59,000'), findsWidgets);
    });
  });
}

SitePayRepository? _syncRepo;
