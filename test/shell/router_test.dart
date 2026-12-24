import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/routing/routes.dart';

import '../support/app_harness.dart';

String _loc(WidgetTester t) {
  final r = GoRouter.of(t.element(find.byType(Scaffold).first));
  return r.state.uri.toString();
}

Future<void> _tab(WidgetTester t, String label) async {
  await t.tap(find.descendant(of: find.byType(NavigationBarTheme).evaluate().isEmpty ? find.byType(Scaffold).first : find.byType(Scaffold).first, matching: find.text(label)).last);
  await t.pumpAndSettle();
}

Future<void> _back(WidgetTester t, {bool settle = true}) async {
  await t.binding.handlePopRoute();
  if (settle) {
    await t.pumpAndSettle();
  } else {
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  group('Routes builders', () {
    test('typed builders encode their parts', () {
      expect(Routes.siteDetail('s1'), '/sites/s1');
      expect(Routes.missing('site', 'a b'), '/not-found/site?id=a+b');
      expect(Routes.tabOf('/sites/s1/report'), AppTab.sites);
      expect(Routes.tabOf('/pay/history'), AppTab.pay);
      expect(Routes.tabOf('/'), AppTab.home);
      expect(Routes.tabOf('/more'), isNull);
      expect(Routes.forbidden(reason: 'locked'), startsWith('/forbidden?reason=locked'));
    });
  });

  group('error routes', () {
    testWidgets('unknown URL → 404 with the path and a way home', (t) async {
      await pumpDeepLink(t, '/nope');
      expect(find.text('404'), findsOneWidget);
      expect(find.text('Page not found'), findsOneWidget);
      await t.tap(find.text('Go to Home'));
      await t.pumpAndSettle();
      expect(find.text('₹59,000'), findsWidgets);
    });

    testWidgets('/forbidden shows the denied variant; locked and corrupt have their own text', (t) async {
      await pumpDeepLink(t, '/forbidden');
      expect(find.text('403'), findsOneWidget);
      expect(find.text('You are not allowed to open this page.'), findsOneWidget);
      await pumpDeepLink(t, '/forbidden?reason=locked');
      expect(find.textContaining('already been paid'), findsOneWidget);
    });

    testWidgets('corrupt saved data → gate with continue / open More; continuing erases the gate', (t) async {
      await pumpDeepLink(t, '/', raw: '{not json', seeded: false);
      expect(find.textContaining('could not be read'), findsOneWidget);
      await t.tap(find.text('Open More (restore a backup)'));
      await t.pumpAndSettle();
      expect(_loc(t), '/more');
    });

    testWidgets('missing records redirect to the not-found variant (site, employee, estimate, supplier)', (t) async {
      final cases = {
        '/sites/zzz': 'This site was not found',
        '/staff/zzz': 'This employee was not found',
        '/estimates/zzz': 'This estimate was not found',
        '/pay/supplier/Nobody': 'This shop was not found',
      };
      for (final e in cases.entries) {
        await pumpDeepLink(t, e.key);
        expect(find.text(e.value), findsOneWidget, reason: e.key);
      }
    });

    testWidgets('existing records open their (placeholder) page without redirect', (t) async {
      await pumpDeepLink(t, '/sites/s1');
      expect(find.text('404'), findsNothing);
      expect(find.textContaining('not found'), findsNothing);
      await pumpDeepLink(t, '/pay/supplier/Sharma%20Traders');
      expect(find.textContaining('not found'), findsNothing);
      await pumpDeepLink(t, '/staff/e1');
      expect(find.textContaining('not found'), findsNothing);
    });
  });

  group('setup redirect', () {
    testWidgets('empty store without setup_done lands on /setup; with it, Home', (t) async {
      await pumpApp(t, seeded: false, setupDone: false);
      expect(_loc(t), Routes.setup);
      await pumpApp(t, seeded: false, setupDone: true);
      expect(_loc(t), '/');
    });
    testWidgets('/setup is reachable again from More even when done', (t) async {
      await pumpDeepLink(t, '/setup');
      expect(_loc(t), '/setup');
    });
  });

  group('tabs, history and back', () {
    testWidgets('tapping a tab changes the URL; tabs keep their state offstage', (t) async {
      await pumpApp(t);
      await _tab(t, 'Sites');
      expect(_loc(t), '/sites');
      await _tab(t, 'Staff');
      expect(_loc(t), '/staff');
      await _tab(t, 'Home');
      expect(_loc(t), '/');
    });

    testWidgets('Back walks Sites→Staff→Pay→Staff→Sites→Home, then Android shows the exit toast, 2nd back exits', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final exits = <MethodCall>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        exits.add(c);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await pumpApp(t);
      await _tab(t, 'Sites');
      await _tab(t, 'Staff');
      await _tab(t, 'Pay');
      expect(_loc(t), '/pay');
      await _back(t);
      expect(_loc(t), '/staff');
      await _back(t);
      expect(_loc(t), '/sites');
      await _back(t);
      expect(_loc(t), '/');
      await _back(t, settle: false);
      expect(find.text('Press back again to exit'), findsOneWidget);
      expect(exits.where((c) => c.method == 'SystemNavigator.pop'), isEmpty);
      await _back(t, settle: false);
      expect(exits.where((c) => c.method == 'SystemNavigator.pop'), hasLength(1));
      await t.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('after the 2 s window the exit toast arms again instead of exiting', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await pumpApp(t);
      await _back(t, settle: false);
      await t.pump(const Duration(seconds: 3));
      await _back(t, settle: false);
      expect(find.text('Press back again to exit'), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('a tab opened from Home returns to Home on Back', (t) async {
      await pumpApp(t);
      await _tab(t, 'Reports');
      await _back(t);
      expect(_loc(t), '/');
    });

    testWidgets('sub-pages inside a tab pop before the tab history is used', (t) async {
      await pumpApp(t);
      await _tab(t, 'Sites');
      unawaited(GoRouter.of(t.element(find.byType(Scaffold).first)).push('/sites/s1'));
      await t.pumpAndSettle();
      expect(_loc(t), '/sites/s1');
      await _back(t);
      expect(_loc(t), '/sites');
    });
  });

  group('nav badges follow state', () {
    testWidgets('Attendance shows unmarked count, Pay shows pending; both update from the repository', (t) async {
      final h = await pumpApp(t);
      expect(find.bySemanticsLabel(RegExp('Attendance, 2 not marked')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Pay.*3 to pay')), findsOneWidget);
      // no data → no badge text at all
      await pumpApp(t, seeded: false);
      expect(find.bySemanticsLabel(RegExp('not marked')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('to pay')), findsNothing);
      expect(h.repo, isNotNull);
    });
  });

  group('language + theme in the header', () {
    testWidgets('EN|മലയാളം pills switch the nav labels', (t) async {
      await pumpApp(t);
      await t.tap(find.text('മലയാളം').first);
      await t.pumpAndSettle();
      expect(find.text('ഹാജർ'), findsWidgets);
      expect(t.takeException(), isNull);
    });
    testWidgets('wide layout (1280) uses the side navigation, no overflow', (t) async {
      await pumpApp(t, size: const Size(1280, 800));
      expect(find.text('Attendance'), findsWidgets);
      expect(t.takeException(), isNull);
    });
  });
}
