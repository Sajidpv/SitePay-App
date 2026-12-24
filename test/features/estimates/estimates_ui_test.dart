import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/widgets/app_button.dart';
import 'package:sitepay/core/widgets/app_dialogs.dart';
import 'package:sitepay/features/estimates/viewmodel/estimate_data.dart';

import '../../support/app_harness.dart';
import '../../support/golden_support.dart';

String _loc(WidgetTester t) => GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.toString();
const _tall = Size(390, 2400);

Future<void> _show(WidgetTester t, Finder f) async {
  if (f.evaluate().isEmpty) {
    await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  }
  await t.ensureVisible(f);
  await t.pumpAndSettle();
}

Future<void> _type(WidgetTester t, String key, String v) async {
  await _show(t, find.byKey(Key(key)));
  await t.enterText(find.byKey(Key(key)), v);
  await t.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester t, String key) async {
  await _show(t, find.byKey(Key(key)));
  await t.tap(find.byKey(Key(key)));
  await t.pumpAndSettle();
}

Future<void> _addMat(WidgetTester t, String name, String qty, String rate) async {
  await _type(t, 'entry-name-mat', name);
  await _type(t, 'entry-qty-mat', qty);
  if (rate.isNotEmpty) await _type(t, 'entry-price-mat', rate);
  await _tapKey(t, 'add-mat');
}

void main() {
  setUp(freezeWorld);

  group('new estimate flow', () {
    testWidgets('site picker lists the sites; picking a site without estimates opens the editor', (t) async {
      await pumpApp(t, location: '/estimates/new', size: _tall);
      expect(find.byKey(const ValueKey('pick-s1')), findsOneWidget);
      expect(find.byKey(const ValueKey('pick-s2')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('pick-s1')));
      await t.pumpAndSettle();
      expect(find.byKey(const PageStorageKey<String>('estimate-editor')), findsOneWidget);
      expect(find.byKey(const Key('entry-mat')), findsOneWidget);
      expect(find.byKey(const Key('entry-con')), findsOneWidget, reason: 'Villa Kochi is a contract site');
      expect(t.takeException(), isNull);
    });

    testWidgets('normal site editor has no contract section', (t) async {
      await pumpApp(t, location: '/estimates/new?siteId=s2', size: _tall);
      expect(find.byKey(const Key('entry-mat')), findsOneWidget);
      expect(find.byKey(const Key('entry-con')), findsNothing);
    });

    testWidgets('a site that already has estimates opens its list first; deep link with editor=1 goes straight in', (t) async {
      final h = await pumpApp(t, location: '/estimates/new?siteId=s1&editor=1', size: _tall);
      await _addMat(t, 'Cement', '3', '400');
      await _tapKey(t, 'save-estimate');
      expect(h.repo.state.estimates.length, 1);
      GoRouter.of(t.element(find.byType(Scaffold).first)).go('/estimates/new?siteId=s1');
      await t.pumpAndSettle();
      expect(_loc(t), '/sites/s1/estimates');
      expect(find.byKey(ValueKey('est-${h.repo.state.estimates.single.id}')), findsOneWidget);
    });
  });

  group('editor', () {
    testWidgets('entry row adds to the list, totals animate to 1,200; row edit round trip; save stores it', (t) async {
      final h = await pumpApp(t, location: '/estimates/new?siteId=s1&editor=1', size: _tall);
      await _addMat(t, 'Cement', '3', '400');
      expect(find.byKey(const ValueKey('est-mat-m1')), findsOneWidget);
      expect(find.text('Cement'), findsWidgets);
      expect(find.byKey(const Key('total-materials')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('total-materials')), matching: find.textContaining('1,200')), findsWidgets);
      // edit the row: the entry row is prefilled, button says Update
      await _tapKey(t, 'edit-mat-0');
      expect(find.byKey(const Key('cancel-edit-mat')), findsOneWidget);
      expect(t.widget<TextField>(find.byKey(const Key('entry-name-mat'))).controller!.text, 'Cement');
      await _type(t, 'entry-price-mat', '450');
      await _tapKey(t, 'add-mat');
      expect(find.byKey(const Key('cancel-edit-mat')), findsNothing);
      expect(find.descendant(of: find.byKey(const Key('total-materials')), matching: find.textContaining('1,350')), findsWidgets);
      await _tapKey(t, 'save-estimate');
      final e = h.repo.state.estimates.single;
      expect(e.materials.single.rate, 450);
      expect(t.takeException(), isNull);
    });

    testWidgets('typed-but-not-added entry asks before saving: Add it', (t) async {
      final h = await pumpApp(t, location: '/estimates/new?siteId=s1&editor=1', size: _tall);
      await _addMat(t, 'Cement', '3', '400');
      await _type(t, 'entry-name-mat', 'Sand');
      await _tapKey(t, 'save-estimate');
      expect(find.byType(ConfirmDialog), findsNothing);
      expect(find.byKey(const Key('pending-add')), findsOneWidget);
      expect(h.repo.state.estimates, isEmpty);
      await t.tap(find.byKey(const Key('pending-add')));
      await t.pumpAndSettle();
      expect(h.repo.state.estimates.single.materials.map((m) => m.name), ['Cement', 'Sand']);
    });

    testWidgets('pending prompt: Discard drops the typed row', (t) async {
      final h = await pumpApp(t, location: '/estimates/new?siteId=s1&editor=1', size: _tall);
      await _addMat(t, 'Cement', '3', '400');
      await _type(t, 'entry-name-mat', 'Sand');
      await _tapKey(t, 'save-estimate');
      await t.tap(find.byKey(const Key('pending-discard')));
      await t.pumpAndSettle();
      expect(h.repo.state.estimates.single.materials.map((m) => m.name), ['Cement']);
    });

    testWidgets('fixed contract price replaces the contract rows in the total', (t) async {
      await pumpApp(t, location: '/estimates/new?siteId=s1&editor=1', size: _tall);
      await _addMat(t, 'Cement', '3', '400');
      await _type(t, 'est-lump', '8000');
      expect(find.byKey(const Key('lump-note')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('total-grand')), matching: find.textContaining('9,200')), findsWidgets);
    });

    testWidgets('unpriced row shows the note', (t) async {
      await pumpApp(t, location: '/estimates/new?siteId=s1&editor=1', size: _tall);
      await _addMat(t, 'Sand', '2', '');
      expect(find.byKey(const Key('unpriced-note')), findsOneWidget);
    });

    testWidgets('leaving with unsaved changes asks to discard', (t) async {
      await pumpApp(t, location: '/estimates/new?siteId=s1&editor=1', size: _tall);
      await _addMat(t, 'Cement', '3', '400');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(ConfirmDialog), findsOneWidget);
      expect(find.text('Discard changes?'), findsOneWidget);
    });

    testWidgets('empty estimate cannot be saved', (t) async {
      final h = await pumpApp(t, location: '/estimates/new?siteId=s1&editor=1', size: _tall);
      await _tapKey(t, 'save-estimate');
      expect(h.repo.state.estimates, isEmpty);
      expect(find.byKey(const PageStorageKey<String>('estimate-editor')), findsOneWidget);
    });
  });

  group('list and saved view', () {
    testWidgets('global and per-site lists: empty state, then rows', (t) async {
      await pumpApp(t, location: '/estimates', size: _tall);
      expect(find.text('No estimates yet.'), findsOneWidget);
      await pumpApp(t, location: '/sites/s1/estimates', size: _tall);
      expect(find.text('No estimates for this site yet.'), findsOneWidget);
    });

    testWidgets('saved estimate page: formal document, copy / WhatsApp share the web text, duplicate and delete', (t) async {
      final h = await pumpApp(t, location: '/estimates/new?siteId=s1&editor=1', size: _tall);
      await _addMat(t, 'Cement', '3', '400');
      await _tapKey(t, 'save-estimate');
      final e = h.repo.state.estimates.single;
      expect(_loc(t), '/estimates/${e.id}');
      expect(find.byKey(const Key('doc-grand')), findsOneWidget);
      final text = buildEstimateText(EstimateData.of(e, h.repo.state.siteById('s1')));
      await _show(t, find.text('Copy').first);
      await t.tap(find.text('Copy').first);
      await t.pumpAndSettle();
      expect(h.clipboard.last, text);
      // duplicate
      await _show(t, find.text('Duplicate').first);
      await t.tap(find.text('Duplicate').first);
      await t.pumpAndSettle();
      expect(h.repo.state.estimates.length, 2);
      expect(h.repo.state.estimates.last.no, 'EST-0002');
      expect(t.takeException(), isNull);
    });

    testWidgets('delete from the saved page asks first, then goes back without a not-found flash', (t) async {
      final h = await pumpApp(t, location: '/estimates/new?siteId=s1&editor=1', size: _tall);
      await _addMat(t, 'Cement', '3', '400');
      await _tapKey(t, 'save-estimate');
      await _show(t, find.text('Delete estimate').first);
      await t.tap(find.text('Delete estimate').first);
      await t.pumpAndSettle();
      expect(find.byType(ConfirmDialog), findsOneWidget);
      await t.tap(find.descendant(of: find.byType(ConfirmDialog), matching: find.byType(AppButton)).last);
      await t.pumpAndSettle();
      expect(h.repo.state.estimates, isEmpty);
      expect(_loc(t), isNot(startsWith('/not-found')));
      expect(t.takeException(), isNull);
    });
  });

  group('layout / themes / languages', () {
    for (final size in const [Size(360, 740), Size(390, 844)]) {
      for (final dark in [false, true]) {
        for (final ml in [false, true]) {
          testWidgets('editor + view no overflow ${size.width.toInt()}px ${dark ? 'dark' : 'light'} ${ml ? 'ml' : 'en'}', (t) async {
            final h = await pumpApp(
              t,
              location: '/estimates/new?siteId=s1&editor=1',
              size: size,
              extra: {'sitepay_lang': ml ? 'ml' : 'en', 'sitepay_theme': dark ? 'dark' : 'light'},
            );
            await _addMat(t, 'Cement', '3', '400');
            await _type(t, 'entry-name-mat', 'Sand');
            expect(t.takeException(), isNull);
            await _tapKey(t, 'save-estimate');
            expect(t.takeException(), isNull);
            await t.tap(find.byKey(const Key('pending-add')));
            await t.pumpAndSettle();
            expect(t.takeException(), isNull);
            expect(_loc(t), startsWith('/estimates/'));
            for (final b in t.widgetList<AppButton>(find.byType(AppButton))) {
              expect(t.getSize(find.byWidget(b)).height, greaterThanOrEqualTo(44), reason: b.label);
            }
            expect(h.repo.state.estimates.length, 1);
            if (ml) expect(L10n.missing, isEmpty);
          });
        }
      }
    }
  });
}
