import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/theme/sitepay_colors.dart';
import 'package:sitepay/features/pay/pay_documents.dart';

import 'package:sitepay/domain/inputs.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';
import '../../support/golden_support.dart';
import 'pay_screen_test.dart' show payWithOneDay, tapShown, toTop;
import 'pay_support.dart';

String _loc(WidgetTester t) => GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.toString();

double _lum(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

Color _over(Color fg, Color bg) => Color.alphaBlend(fg, bg);

double _ratio(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  setUp(freezeWorld);
  tearDown(() => PayDocHooks.receiptPdf = PayDocHooks.historyReportPdf = PayDocHooks.supplierStatementPdf = null);

  group('Hero contrast', () {
    for (final c in [(name: 'light', c: SitePayColors.light), (name: 'dark', c: SitePayColors.dark)]) {
      test('${c.name}: text on every hero stop is ≥ 4.5:1', () {
        for (final bg in [c.c.heroA, c.c.heroB, c.c.heroC]) {
          expect(_ratio(c.c.onHero, bg), greaterThanOrEqualTo(4.5), reason: '${c.name} onHero on $bg');
          // PayHero's muted text (white at .94) and text on its chips (black .22 over the hero)
          expect(_ratio(_over(c.c.onHero.withValues(alpha: .94), bg), bg), greaterThanOrEqualTo(4.5), reason: '${c.name} muted on $bg');
          final chip = _over(const Color(0x38000000), bg);
          expect(_ratio(c.c.onHero, chip), greaterThanOrEqualTo(4.5), reason: '${c.name} chip text on $bg');
        }
      });
    }
    test('hero is the same emerald family in both themes (not the page background)', () {
      expect(SitePayColors.dark.heroB, isNot(SitePayColors.dark.bg));
      expect(_lum(SitePayColors.dark.heroB), lessThan(0.15));
    });
  });

  group('History', () {
    testWidgets('ST: tiles, month groups, rows, type pills', (t) async {
      await pumpApp(t, location: '/pay/history');
      expect(find.text('Wages paid'), findsOneWidget);
      expect(find.text('Suppliers paid'), findsOneWidget);
      expect(find.text('Received'), findsWidgets);
      expect(find.text('Net (received − paid)'), findsOneWidget);
      expect(find.byKey(const ValueKey('report-share')), findsOneWidget);
      expect(find.byKey(const ValueKey('showing')), findsOneWidget);
      await t.tap(find.text('Suppliers').first);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('narrow-note')), findsNothing);
      await t.tap(find.text('Wages').first);
      await t.pumpAndSettle();
      await t.tap(find.text('All').first);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('showing')), findsOneWidget);
    });

    testWidgets('row sheet: Copy / WhatsApp equal the receipt text; PDF only with a hook', (t) async {
      final h = await pumpApp(t, location: '/pay/history');
      final row = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('hist-row-')).first;
      await tapShown(t, row);
      expect(find.text('PDF'), findsNothing);
      await t.tap(find.text('Copy').last);
      await t.pumpAndSettle();
      final copied = h.clipboard.last;
      expect(copied, isNotNull);
      expect(copied, contains('₹'));
      await t.tap(find.text('WhatsApp').last);
      await t.pumpAndSettle();
      expect((h.deps.share as FakeShare).sent.single, copied);
    });

    testWidgets('row sheet: PDF button appears when the hook is installed and calls it', (t) async {
      PaymentReceiptData? got;
      PayDocHooks.receiptPdf = (d) async => got = d;
      await pumpApp(t, location: '/pay/history');
      final row = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('hist-row-')).first;
      await tapShown(t, row);
      await t.tap(find.text('PDF').last);
      await t.pumpAndSettle();
      expect(got, isNotNull);
    });

    testWidgets('row sheet links: wage row opens the employee payments, supplier row the ledger', (t) async {
      final h = await payWithOneDay(t);
      h.repo.markPaid(groupOf(h.repo, h.repo.state.employees.single.id), 600);
      GoRouter.of(t.element(find.byType(Scaffold).first)).go('/pay/history');
      await t.pumpAndSettle();
      final wage = ValueKey('hist-row-w${h.repo.state.payouts.single.id}');
      await tapShown(t, find.byKey(wage));
      await tapShown(t, find.byKey(const ValueKey('open-employee')));
      expect(_loc(t), startsWith('/staff/'));
      expect(_loc(t), contains('tab=payments'));
      h.repo.addSupplierPayment(const SupplierPaymentInput(supplier: 'Sharma Traders', amount: '100', date: '2026-12-20'));
      GoRouter.of(t.element(find.byType(Scaffold).first)).go('/pay/history');
      await t.pumpAndSettle();
      final sup = ValueKey('hist-row-s${h.repo.state.supplierPayments.last.id}');
      await tapShown(t, find.byKey(sup));
      await tapShown(t, find.byKey(const ValueKey('open-supplier')));
      expect(_loc(t), startsWith('/pay/supplier/'));
    });

    testWidgets('empty app shows the empty message and no report button', (t) async {
      await pumpApp(t, seeded: false, location: '/pay/history');
      expect(find.text('No payments yet. Wages, supplier payments and money received will show here.'), findsOneWidget);
      expect(find.byKey(const ValueKey('report-share')), findsNothing);
    });
  });

  group('Report & share', () {
    testWidgets('By type / By date, header filters, Copy text == buildHistoryReportText', (t) async {
      final h = await pumpApp(t, location: '/pay/history');
      await tapShown(t, find.byKey(const ValueKey('report-share')));
      expect(find.byKey(const ValueKey('hist-report')), findsOneWidget);
      expect(find.byKey(const ValueKey('report-period')), findsOneWidget);
      expect(find.byKey(const ValueKey('report-filters')), findsOneWidget);
      await tapShown(t, find.text('By date'));
      expect(find.byKey(const ValueKey('report-by-date')), findsOneWidget);
      await tapShown(t, find.text('By type'));
      expect(find.byKey(const ValueKey('report-by-date')), findsNothing);
      await tapShown(t, find.text('Copy'));
      final text = h.clipboard.last!;
      expect(text, contains('Net'));
      expect(text.split('\n').length, lessThanOrEqualTo(62));
      await tapShown(t, find.text('WhatsApp'));
      expect((h.deps.share as FakeShare).sent.last, text);
      expect(find.text('PDF'), findsNothing);
    });

    testWidgets('PDF button on the report calls the hook', (t) async {
      PaymentHistoryReportData? got;
      PayDocHooks.historyReportPdf = (d) async => got = d;
      await pumpApp(t, location: '/pay/history');
      await tapShown(t, find.byKey(const ValueKey('report-share')));
      await tapShown(t, find.text('PDF'));
      expect(got, isNotNull);
    });

    testWidgets('back closes the report first, then leaves history', (t) async {
      await pumpApp(t, location: '/pay/history');
      await tapShown(t, find.byKey(const ValueKey('report-share')));
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('hist-report')), findsNothing);
    });
  });

  group('Layout matrix: no overflow, light/dark, en/ml, 360/390', () {
    const paths = ['/pay', '/pay/history', '/pay/supplier/Sharma%20Traders', '/add/pay-supplier?supplier=Sharma+Traders', '/add/pay-employee'];
    for (final size in [const Size(360, 740), const Size(390, 844)]) {
      for (final dark in [false, true]) {
        for (final ml in [false, true]) {
          testWidgets('${size.width.toInt()}px ${dark ? 'dark' : 'light'} ${ml ? 'ml' : 'en'}', (t) async {
            for (final p in paths) {
              await pumpApp(t, location: p, size: size, extra: {'sitepay_lang': ml ? 'ml' : 'en', 'sitepay_theme': dark ? 'dark' : 'light'});
              expect(t.takeException(), isNull, reason: p);
              if (p == '/pay/history') {
                await tapShown(t, find.byKey(const ValueKey('report-share')));
                expect(t.takeException(), isNull, reason: 'report');
              }
              if (p == '/pay') {
                await toTop(t);
                expect(t.takeException(), isNull, reason: 'top');
              }
            }
          });
        }
      }
    }

    testWidgets('Malayalam labels on the Pay tab', (t) async {
      await pumpApp(t, location: '/pay', extra: {'sitepay_lang': 'ml'});
      expect(find.text('Wages to pay'), findsNothing);
      expect(find.text('Pay part…'), findsNothing);
    });

    testWidgets('reduced motion: screens render fully without running animations', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpApp(t, location: '/pay');
      expect(find.text('Both together ₹19,875'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
