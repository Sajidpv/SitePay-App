import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/widgets/app_button.dart';
import 'package:sitepay/core/widgets/app_dialogs.dart';

import '../../support/app_harness.dart';
import '../../support/golden_support.dart';

String _loc(WidgetTester t) => GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.toString();
const _tall = Size(390, 1600);

Future<void> _scrollTo(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 250, scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
}

void main() {
  setUp(freezeWorld);

  group('Sites tab', () {
    testWidgets('cards show ST numbers; quotes row and action grid exist', (t) async {
      await pumpApp(t, location: '/sites', size: _tall);
      expect(find.text('Villa Kochi'), findsWidgets);
      expect(find.text('Shop Thrissur'), findsWidgets);
      expect(find.text('Flat Aluva'), findsWidgets);
      expect(find.text('+ Add site'), findsWidgets);
      expect(find.text('+ Expense'), findsWidgets);
      expect(find.text('Quotation / Estimate'), findsWidgets);
      expect(find.text('Report'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('tapping a card opens the detail; the ⋯ button opens the menu and does not navigate', (t) async {
      await pumpApp(t, location: '/sites', size: _tall);
      await t.tap(find.byKey(const ValueKey('more-s1')));
      await t.pumpAndSettle();
      expect(_loc(t), '/sites');
      for (final l in ['Edit site', 'Change status', 'Report', 'Estimates', 'Delete site']) {
        expect(find.text(l), findsWidgets, reason: l);
      }
      await t.tap(find.text('Estimates').last);
      await t.pumpAndSettle();
      expect(_loc(t), '/sites/s1/estimates');
      GoRouter.of(t.element(find.byType(Scaffold).first)).go('/sites');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('card-s2')));
      await t.pumpAndSettle();
      expect(_loc(t), '/sites/s2');
    });

    testWidgets('delete site: confirm dialog lists the cascade, Cancel keeps it, Delete removes it', (t) async {
      final h = await pumpApp(t, location: '/sites', size: _tall);
      await t.tap(find.byKey(const ValueKey('more-s1')));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete site').last);
      await t.pumpAndSettle();
      expect(find.byType(ConfirmDialog), findsOneWidget);
      expect(find.textContaining('Credit purchases (1'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(h.repo.state.siteById('s1'), isNotNull);
      await t.tap(find.byKey(const ValueKey('more-s1')));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete site').last);
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: find.byType(ConfirmDialog), matching: find.byType(AppButton)).last);
      await t.pumpAndSettle();
      expect(h.repo.state.siteById('s1'), isNull);
      expect(find.byKey(const ValueKey('card-s1')), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('empty book shows the empty state with the add action', (t) async {
      await pumpApp(t, location: '/sites', seeded: false);
      expect(find.text('No sites yet.'), findsOneWidget);
      expect(find.text('+ Add site'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('add site form: validation message, then saving adds a card', (t) async {
      final h = await pumpApp(t, location: '/sites', size: _tall);
      await t.tap(find.text('+ Add site').first);
      await t.pumpAndSettle();
      expect(find.byKey(const Key('site-name')), findsOneWidget);
      await t.tap(find.widgetWithText(AppButton, 'Save').last);
      await t.pumpAndSettle();
      expect(h.repo.state.sites.length, 3);
      expect(find.textContaining('name'), findsWidgets);
      await t.enterText(find.byKey(const Key('site-name')), 'Hill View');
      await t.pumpAndSettle();
      await t.tap(find.text('Normal').last);
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(AppButton, 'Save').last);
      await t.pumpAndSettle();
      expect(h.repo.state.sites.length, 4);
      expect(find.text('Hill View', skipOffstage: false), findsWidgets);
      expect(t.takeException(), isNull);
    });
  });

  group('Site detail', () {
    testWidgets('Villa Kochi: hero profit, receipts and expenses', (t) async {
      await pumpApp(t, location: '/sites/s1', size: _tall);
      expect(find.byKey(const Key('hero-profit')), findsOneWidget);
      expect(find.textContaining('11,325'), findsWidgets);
      expect(find.textContaining('75,000'), findsWidgets);
      await _scrollTo(t, find.byKey(const ValueKey('exp-x1')));
      expect(find.byKey(const ValueKey('exp-x1')), findsOneWidget);
      await _scrollTo(t, find.byKey(const ValueKey('rec-r1')));
      expect(find.byKey(const ValueKey('rec-r1')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('payment received / expense buttons open the forms; saving a receipt updates the hero', (t) async {
      final h = await pumpApp(t, location: '/sites/s1', size: _tall);
      await _scrollTo(t, find.text('+ Payment received').first);
      await t.tap(find.text('+ Payment received').first);
      await t.pumpAndSettle();
      expect(_loc(t), startsWith('/add/receipt'));
      await t.tap(find.byKey(const Key('receipt-amount')));
      await t.enterText(find.byKey(const Key('receipt-amount')), '5000');
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(AppButton, 'Save').last);
      await t.pumpAndSettle();
      expect(h.repo.state.siteReceipts.where((r) => r.siteId == 's1').length, 2);
      expect(find.byKey(const Key('receipt-amount')), findsNothing);
      expect(find.textContaining('16,325'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('receipt form rejects a non-number without closing', (t) async {
      final h = await pumpApp(t, location: '/add/receipt?siteId=s1', size: _tall);
      await t.enterText(find.byKey(const Key('receipt-amount')), 'abc');
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(AppButton, 'Save').last);
      await t.pumpAndSettle();
      expect(h.repo.state.siteReceipts.length, 3);
      expect(find.byKey(const Key('receipt-amount')), findsOneWidget);
    });

    testWidgets('delete the site from the detail goes back without a not-found flash', (t) async {
      final h = await pumpApp(t, location: '/sites', size: _tall);
      await t.tap(find.byKey(const ValueKey('card-s2')));
      await t.pumpAndSettle();
      await _scrollTo(t, find.text('Delete site'));
      await t.tap(find.text('Delete site'));
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: find.byType(ConfirmDialog), matching: find.byType(AppButton)).last);
      await t.pumpAndSettle();
      expect(h.repo.state.siteById('s2'), isNull);
      expect(_loc(t), '/sites');
      expect(t.takeException(), isNull);
    });

    testWidgets('change status via the sheet: completed shows the closing summary', (t) async {
      final h = await pumpApp(t, location: '/sites/s1', size: _tall);
      await _scrollTo(t, find.text('Change status').first);
      await t.tap(find.text('Change status').first);
      await t.pumpAndSettle();
      await t.tap(find.text('Completed').last);
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(AppButton, 'Save').last);
      await t.pumpAndSettle();
      expect(find.byType(ConfirmDialog), findsOneWidget);
      expect(find.textContaining('75,000'), findsWidgets);
      await t.tap(find.text('Mark completed'));
      await t.pumpAndSettle();
      expect(h.repo.state.siteById('s1')!.status, 'completed');
      expect(t.takeException(), isNull);
    });
  });

  group('Site report', () {
    testWidgets('renders the overall figures and the share bar copies the web text', (t) async {
      final h = await pumpApp(t, location: '/sites/s1/report', size: _tall);
      expect(find.textContaining('Villa Kochi'), findsWidgets);
      expect(find.textContaining('25,000'), findsWidgets);
      await _scrollTo(t, find.text('Copy'));
      await t.tap(find.text('Copy'));
      await t.pumpAndSettle();
      expect(h.clipboard.last, contains('Villa Kochi'));
      expect(t.takeException(), isNull);
    });
  });

  group('Router: missing things', () {
    for (final p in ['/sites/zz', '/sites/zz/report', '/sites/zz/estimates', '/estimates/zz', '/estimates/zz/edit', '/estimates/new?siteId=zz']) {
      testWidgets('$p -> not found page', (t) async {
        await pumpApp(t, location: p);
        expect(_loc(t), startsWith('/not-found'), reason: p);
        expect(t.takeException(), isNull);
      });
    }
  });

  group('sheets and dialogs fit 360px (ml, dark)', () {
    testWidgets('⋯ menu, add/edit site form, status sheet, delete dialog', (t) async {
      await pumpApp(t, location: '/sites', size: const Size(360, 740), extra: {'sitepay_lang': 'ml', 'sitepay_theme': 'dark'});
      await _scrollTo(t, find.byKey(const ValueKey('more-s1')));
      await t.tap(find.byKey(const ValueKey('more-s1')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await _scrollTo(t, find.byKey(const ValueKey('more-s1')));
      await t.tap(find.byKey(const ValueKey('more-s1')));
      await t.pumpAndSettle();
      final rows = find.byType(InkWell);
      expect(rows, findsWidgets);
      await t.tap(find.byIcon(Icons.edit_outlined).last);
      await t.pumpAndSettle();
      expect(find.byKey(const Key('site-name')), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.byType(AppButton).last);
      await t.pumpAndSettle();
      await _scrollTo(t, find.byKey(const ValueKey('more-s1')));
      await t.tap(find.byKey(const ValueKey('more-s1')));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.flag_outlined).last);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await _scrollTo(t, find.byKey(const ValueKey('more-s1')));
      await t.tap(find.byKey(const ValueKey('more-s1')));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.delete_outline_rounded).last);
      await t.pumpAndSettle();
      expect(find.byType(ConfirmDialog), findsOneWidget);
      expect(t.takeException(), isNull);
      expect(L10n.missing, isEmpty);
    });
  });

  group('layout / themes / languages', () {
    final pages = [
      '/sites',
      '/sites/s1',
      '/sites/s2',
      '/sites/s3/report',
      '/sites/s1/estimates',
      '/estimates',
      '/estimates/new',
      '/add/receipt?siteId=s1',
      '/add/expense?siteId=s1',
      '/estimates/new?siteId=s1&editor=1',
    ];
    for (final size in const [Size(360, 740), Size(390, 844)]) {
      for (final dark in [false, true]) {
        for (final ml in [false, true]) {
          testWidgets('no overflow ${size.width.toInt()}px ${dark ? 'dark' : 'light'} ${ml ? 'ml' : 'en'}', (t) async {
            for (final p in pages) {
              await pumpApp(t, location: p, size: size, extra: {'sitepay_lang': ml ? 'ml' : 'en', 'sitepay_theme': dark ? 'dark' : 'light'});
              expect(t.takeException(), isNull, reason: p);
              for (final b in t.widgetList<AppButton>(find.byType(AppButton))) {
                expect(t.getSize(find.byWidget(b)).height, greaterThanOrEqualTo(44), reason: '$p ${b.label}');
              }
              if (ml) expect(L10n.missing, isEmpty, reason: p);
            }
          });
        }
      }
    }
  });
}
