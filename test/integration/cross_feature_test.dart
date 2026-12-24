import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/state/nav_badges_cubit.dart';
import 'package:sitepay/core/widgets/app_button.dart';
import 'package:sitepay/core/widgets/app_sheet.dart';
import 'package:sitepay/core/widgets/toast.dart';
import 'package:sitepay/domain/home.dart' show navBadges;
import 'package:sitepay/domain/inputs.dart';
import 'package:sitepay/domain/estimates.dart';
import 'package:sitepay/domain/home.dart' show homeSummary;
import 'package:sitepay/domain/wages.dart';

import '../features/pay/pay_support.dart' show groupOf;
import '../support/app_harness.dart';
import '../support/golden_support.dart';

String _loc(WidgetTester t) => GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.toString();
NavBadgesState _badges(WidgetTester t) => BlocProvider.of<NavBadgesCubit>(t.element(find.byType(Scaffold).first)).state;
void _push(WidgetTester t, String l) => GoRouter.of(t.element(find.byType(Scaffold).first)).push(l);
void _go(WidgetTester t, String l) => GoRouter.of(t.element(find.byType(Scaffold).first)).go(l);

void main() {
  setUp(freezeWorld);

  group('attendance → pay → home', () {
    testWidgets('ticking a day moves the nav badges, the Pay screen and the Home today card together', (t) async {
      final h = await pumpApp(t, size: const Size(390, 1600));
      final before = navBadges(h.repo.state);
      expect(_badges(t).unmarked, before.unmarked);
      expect(_badges(t).payN, before.payN);
      // ST: nobody is marked on 2026-12-20
      expect(before.unmarked, 2);
      h.repo.toggleAttendance(empId: 'e1', date: '2026-12-20');
      await t.pumpAndSettle();
      expect(_badges(t).unmarked, 1);
      expect(find.text('1'), findsWidgets); // Attendance badge
      // wages due grew by Raju's 800
      _go(t, '/pay');
      await t.pumpAndSettle();
      expect(find.text('₹4,675'), findsWidgets);
      // Home today card: one present
      _go(t, '/');
      await t.pumpAndSettle();
      expect(find.text('Today’s attendance'), findsWidgets);
      expect(navBadges(h.repo.state).unmarked, 1);
      // un-ticking restores everything
      h.repo.toggleAttendance(empId: 'e1', date: '2026-12-20');
      await t.pumpAndSettle();
      expect(_badges(t).unmarked, 2);
      _go(t, '/pay');
      await t.pumpAndSettle();
      expect(find.text('₹3,875'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('mark paid → history row → undo brings the dues back', (t) async {
      final h = await pumpApp(t, size: const Size(390, 1600));
      final due0 = _badges(t).payN;
      final g = groupOf(h.repo, 'e1');
      h.repo.markPaid(g, 1600);
      await t.pumpAndSettle();
      expect(_badges(t).payN, due0 - 1);
      _go(t, '/pay/history');
      await t.pumpAndSettle();
      final id = h.repo.state.payouts.last.id;
      expect(find.byKey(ValueKey('hist-row-w$id')), findsOneWidget);
      h.repo.undoPayout(id);
      await t.pumpAndSettle();
      expect(h.repo.state.payouts, isEmpty);
      expect(_badges(t).payN, due0);
      expect(t.takeException(), isNull);
    });
  });

  group('site delete cascade', () {
    testWidgets('deleting a site removes its attendance, receipts and expenses everywhere', (t) async {
      final h = await pumpApp(t, size: const Size(390, 1600));
      final s0 = h.repo.state;
      expect(s0.attendance.any((a) => a.siteId == 's1'), isTrue);
      h.repo.deleteSite('s1');
      await t.pumpAndSettle();
      final s = h.repo.state;
      expect(s.sites.any((x) => x.id == 's1'), isFalse);
      expect(s.attendance.any((a) => a.siteId == 's1'), isFalse);
      expect(s.siteReceipts.any((a) => a.siteId == 's1'), isFalse);
      expect(s.expenses.any((a) => a.siteId == 's1'), isFalse);
      _go(t, '/sites/s1');
      await t.pumpAndSettle();
      expect(_loc(t), startsWith('/not-found/site'));
      _go(t, '/sites');
      await t.pumpAndSettle();
      expect(find.text('Villa Kochi'), findsNothing);
      expect(find.text('Shop Thrissur'), findsOneWidget);
    });
  });

  group('estimates are quotes only', () {
    testWidgets('saving, duplicating and deleting an estimate changes no Home / Pay number', (t) async {
      final h = await pumpApp(t, size: const Size(390, 1600));
      final home0 = homeSummary(h.repo.state, range: 'all').all;
      final badges0 = navBadges(h.repo.state);
      final dues0 = Map<String, double>.of(wagesDue(h.repo.state));
      final res = h.repo.saveEstimate(
        const EstimateDraft(
          title: 'Quote',
          date: '2026-12-20',
          mats: [EstMaterialDraft(name: 'Cement', qty: '3', unit: 'bag', rate: '400')],
        ),
        siteId: 's2',
      );
      expect(res.isOk, isTrue, reason: '${res.error}');
      h.repo.duplicateEstimate(h.repo.state.estimates.single.id);
      await t.pumpAndSettle();
      expect(h.repo.state.estimates.length, 2);
      final home1 = homeSummary(h.repo.state, range: 'all').all;
      expect(home1.received, home0.received);
      expect(home1.spent, home0.spent);
      expect(navBadges(h.repo.state).payN, badges0.payN);
      expect(wagesDue(h.repo.state), dues0);
      for (final e in [...h.repo.state.estimates]) {
        h.repo.deleteEstimate(e.id);
      }
      expect(homeSummary(h.repo.state, range: 'all').all.received, home0.received);
    });

    testWidgets('an estimate saved with contract items on a site that is no longer Contract: the saved view keeps the grand total', (t) async {
      final h = await pumpApp(t, size: const Size(390, 2400));
      final r = h.repo.saveEstimate(
        const EstimateDraft(
          title: 'Q',
          date: '2026-12-20',
          mats: [EstMaterialDraft(name: 'Cement', qty: '3', unit: 'bag', rate: '400')],
          cons: [EstContractDraft(kind: 'labour', name: 'Plaster', amount: '5000')],
        ),
        siteId: 's1',
      );
      expect(r.isOk, isTrue, reason: '${r.error}');
      final id = h.repo.state.estimates.single.id;
      expect(estimateTotals(h.repo.state.estimates.single).grand, 6200);
      // s1 becomes a Normal site
      h.repo.editSite('s1', const SiteInput(name: 'Villa Kochi', type: 'normal'));
      _go(t, '/estimates/$id');
      await t.pumpAndSettle();
      // web behaviour: the saved document is rendered from the estimate, so it still shows 6,200
      expect(t.widget<Text>(find.byKey(const Key('doc-grand'))).data, '₹6,200');
      expect(t.takeException(), isNull);
    });
  });

  group('shared shell behaviour', () {
    testWidgets('daily prompt opens once at start, marks the day seen, and does not come back', (t) async {
      final h = await pumpApp(t, dailyPrompt: true);
      await t.pumpAndSettle();
      expect(find.text('Today’s attendance'), findsWidgets);
      expect(h.repo.promptSeenToday, isFalse);
      await t.tap(find.text('Later').first);
      await t.pumpAndSettle();
      expect(h.repo.promptSeenToday, isTrue);
      _go(t, '/sites');
      await t.pumpAndSettle();
      _go(t, '/');
      await t.pumpAndSettle();
      expect(find.byType(AppSheet), findsNothing);
    });

    testWidgets('no daily prompt during the first-run tour', (t) async {
      final h = await pumpApp(t, seeded: false, setupDone: false, dailyPrompt: true);
      expect(_loc(t), '/setup');
      expect(find.byType(AppSheet), findsNothing);
      expect(h.repo.promptSeenToday, isFalse);
    });

    testWidgets('tapping the scrim closes a sheet (and so does a drag down)', (t) async {
      await pumpApp(t, location: '/sites/s1', size: const Size(390, 844));
      _push(t, '/add/receipt?siteId=s1');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('receipt-amount')), findsOneWidget);
      await t.tapAt(const Offset(195, 40));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('receipt-amount')), findsNothing);
      // again, by dragging the sheet down
      _push(t, '/add/receipt?siteId=s1');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('receipt-amount')), findsOneWidget);
      await t.fling(find.text('Payment received').first, const Offset(0, 500), 1500);
      await t.pumpAndSettle();
      expect(find.byKey(const Key('receipt-amount')), findsNothing);
    });

    testWidgets('toasts work on a deep-linked sheet (no Scaffold below it) and expire', (t) async {
      await pumpApp(t, location: '/add/receipt?siteId=s1');
      final ctx = t.element(find.byKey(const Key('receipt-amount')));
      AppToast.success(ctx, 'Saved it');
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Saved it'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.text('Saved it'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('writes do not re-resolve the route: a sheet closed right after Save stays closed', (t) async {
      final h = await pumpApp(t, location: '/sites/s2', size: const Size(390, 1600));
      _push(t, '/add/expense?siteId=s2');
      await t.pumpAndSettle();
      expect(_loc(t), startsWith('/add/expense'));
      await t.enterText(find.byKey(const Key('expense-amount')), '250');
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(AppButton, 'Save').last);
      await t.pumpAndSettle();
      expect(h.repo.state.expenses.any((e) => e.amount == 250), isTrue);
      expect(find.byKey(const Key('expense-amount')), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('per-site view chips: Labour / Materials / Other costs on the site report and the site page', (t) async {
      await pumpApp(t, location: '/sites/s1/report', size: const Size(390, 2400));
      for (final c in ['Labour', 'Materials', 'Other costs']) {
        await t.tap(find.text(c).first);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: c);
      }
      await t.tap(find.text('Overall').first);
      await t.pumpAndSettle();
      expect(find.text('Received vs Cost'), findsOneWidget);
      _go(t, '/sites/s1');
      await t.pumpAndSettle();
      await t.tap(find.text('Labour').first);
      await t.pumpAndSettle();
      expect(find.text('Cost by worker'), findsOneWidget);
      await t.tap(find.text('Materials').first);
      await t.pumpAndSettle();
      expect(find.text('By shop / supplier'), findsOneWidget);
    });
  });
}
