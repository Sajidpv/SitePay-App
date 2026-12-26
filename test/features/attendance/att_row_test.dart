import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/data/models/attendance.dart';

import 'att_harness.dart';

const today = '2026-12-20';

/// Raju: present at Villa Kochi, Food preset overridden to 150, OT ₹200, extra Vehicle ₹75 (= ₹1,225).
/// Biju: unmarked. Sam: absent. Old Joe: inactive but marked. Pete: paid.
Map<String, dynamic> rowsJson() {
  final j = richJson();
  final emps = j['employees'] as List;
  emps.add({'id': 'e4', 'name': 'Sam', 'dailyWage': 600, 'otRate': null, 'allowances': <dynamic>[], 'active': true});
  emps.add({'id': 'e5', 'name': 'Pete', 'dailyWage': 800, 'otRate': 100, 'allowances': <dynamic>[], 'active': true});
  (j['attendance'] as List)
    ..add(
      rec(
        today,
        'e1',
        site: 's1',
        allow: ['a1'],
        amts: {'a1': 150},
        otAmount: 200,
        extras: [
          {'label': 'Vehicle', 'amount': 75},
        ],
      ),
    )
    ..add(rec(today, 'e3', site: 's2'))
    ..add(rec(today, 'e5', site: 's1', payoutId: 'p9'));
  (j['payouts'] as List).add(payoutJson('p9', 'e5', ['${today}_e5']));
  (j['leaves'] ??= <dynamic>[]);
  (j['leaves'] as List).add({'id': 'lv_${today}_e4', 'employeeId': 'e4', 'date': today, 'createdAt': today});
  return j;
}

Future<AttHarness> pumpTall(WidgetTester t, {Map<String, dynamic>? json, bool reduced = false}) =>
    pumpAtt(t, json: json, size: const Size(390, 2200), reduced: reduced);

Finder card(String emp) => find.byKey(ValueKey('att-card-$emp'));
Finder inCard(String emp, Finder f) => find.descendant(of: card(emp), matching: f);
Finder fieldIn(String emp, String key) => find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(EditableText));

AttendanceRecord? recNow(AttHarness h, String emp, [String date = today]) {
  for (final r in h.repo.state.attendance) {
    if (r.date == date && r.employeeId == emp) return r;
  }
  return null;
}

Future<void> scrollTo(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
}

/// Paid days are not in the day list; their (locked) card still shows in the
/// Add attendance sheet.
Future<void> openPaidCard(WidgetTester t) async {
  expect(card('e5'), findsNothing);
  await t.tap(find.byKey(const ValueKey('att-add-fab')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('add-att-emp')));
  await t.pumpAndSettle();
  await t.tap(find.text('Pete').last);
  await t.pumpAndSettle();
  expect(find.byKey(const ValueKey('att-header-e5')), findsOneWidget);
}

Future<void> commit(WidgetTester t) async {
  await t.testTextInput.receiveAction(TextInputAction.done);
  await t.pumpAndSettle();
}

void main() {
  group('card states render without overflow (light/dark × en/ml × 360/390)', () {
    for (final dark in [false, true]) {
      for (final lang in [AppLang.en, AppLang.ml]) {
        for (final w in [360.0, 390.0]) {
          testWidgets('dark=$dark ${lang.name} ${w.toInt()}px', (tester) async {
            final j = rowsJson();
            (j['employees'] as List)[1]['name'] = 'അബ്ദുൽ റഹ്മാൻ കുട്ടി മേനോൻ';
            await pumpAtt(tester, json: j, dark: dark, lang: lang, size: Size(w, 900));
            // open every details panel
            for (final e in ['e1', 'e3']) {
              await scrollTo(tester, find.byKey(ValueKey('att-more-$e')));
              await tester.tap(find.byKey(ValueKey('att-more-$e')));
              await tester.pumpAndSettle();
            }
            await scrollTo(tester, find.byKey(const ValueKey('att-add-allow-e1')));
            await tester.tap(find.byKey(const ValueKey('att-add-allow-e1')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            // every round control keeps a 48 dp target
            for (final k in ['att-check-e1', 'att-absent-e1']) {
              final s = tester.getSize(find.byKey(ValueKey(k)));
              expect(s.width, greaterThanOrEqualTo(48), reason: k);
              expect(s.height, greaterThanOrEqualTo(48), reason: k);
            }
            // the paid card, expanded
            await openPaidCard(tester);
            await tester.ensureVisible(find.byKey(const ValueKey('att-more-e5')));
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(const ValueKey('att-more-e5')));
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey('att-details-e5')), findsOneWidget);
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });

  testWidgets('unmarked, present (collapsed on first render), absent, inactive and paid cards', (tester) async {
    final h = await pumpTall(tester, json: rowsJson());
    // present cards are collapsed when the screen opens
    expect(find.byKey(const ValueKey('att-details-e1')), findsNothing);
    expect(inCard('e1', find.text('₹1,225')), findsOneWidget);
    expect(inCard('e1', find.textContaining('OT ₹200')), findsOneWidget);
    // unmarked: no summary
    expect(find.byKey(const ValueKey('att-more-e2')), findsNothing);
    // absent: badge, muted, not expandable
    await scrollTo(tester, card('e4'));
    expect(inCard('e4', find.text('Absent')), findsOneWidget);
    expect(find.byKey(const ValueKey('att-more-e4')), findsNothing);
    // inactive: badge, no site pill, no absent control
    await scrollTo(tester, card('e3'));
    expect(inCard('e3', find.text('Inactive')), findsOneWidget);
    expect(find.byKey(const ValueKey('att-site-e3')), findsNothing);
    expect(find.byKey(const ValueKey('att-absent-e3')), findsNothing);
    // paid: badge, no absent control
    await openPaidCard(tester);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.byKey(const ValueKey('att-absent-e5')), findsNothing);
    expect(h.repo.state.attendance.length, 8);
  });

  group('taps', () {
    testWidgets('tapping anywhere on the header ticks Present exactly once', (tester) async {
      final h = await pumpTall(tester, json: rowsJson());
      await scrollTo(tester, card('e2'));
      await tester.tap(inCard('e2', find.text('Biju')));
      await tester.pumpAndSettle();
      expect(recNow(h, 'e2'), isNotNull);
      expect(h.repo.state.attendance.where((r) => r.employeeId == 'e2' && r.date == today).length, 1);
      // ticking opened the details panel by itself
      expect(find.byKey(const ValueKey('att-details-e2')), findsOneWidget);
    });

    testWidgets('the round check button toggles once as well (no double toggle from the card)', (tester) async {
      final h = await pumpTall(tester, json: rowsJson());
      await scrollTo(tester, card('e2'));
      await tester.tap(find.byKey(const ValueKey('att-check-e2')));
      await tester.pumpAndSettle();
      expect(recNow(h, 'e2'), isNotNull);
    });

    testWidgets('site pill and chevron do not toggle the card; the pill changes the site of that card only', (tester) async {
      final h = await pumpTall(tester, json: rowsJson());
      await scrollTo(tester, card('e2'));
      await tester.tap(find.byKey(const ValueKey('att-site-e2')));
      await tester.pumpAndSettle();
      expect(find.text('Villa Kochi').last, findsOneWidget);
      await tester.tap(find.text('Shop Thrissur').last);
      await tester.pumpAndSettle();
      expect(recNow(h, 'e2'), isNull); // choosing a site did not tick
      await tester.tap(find.byKey(const ValueKey('att-check-e2')));
      await tester.pumpAndSettle();
      expect(recNow(h, 'e2')!.siteId, 's2');
      expect(recNow(h, 'e1')!.siteId, 's1');
      // chevron of a present card collapses / expands without toggling
      await tester.tap(find.byKey(const ValueKey('att-more-e2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('att-details-e2')), findsNothing);
      expect(recNow(h, 'e2'), isNotNull);
    });

    testWidgets('ticked card can be re-sited, back to No site', (tester) async {
      final h = await pumpTall(tester, json: rowsJson());
      await tester.tap(find.byKey(const ValueKey('att-site-e1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No site').last);
      await tester.pumpAndSettle();
      expect(recNow(h, 'e1')!.siteId, isNull);
    });

    testWidgets('un-ticking asks "Remove attendance?" with the person and date; Cancel keeps, Remove deletes', (tester) async {
      final h = await pumpTall(tester, json: rowsJson());
      await tester.tap(inCard('e1', find.text('Raju')));
      await tester.pumpAndSettle();
      expect(find.text('Remove attendance?'), findsOneWidget);
      expect(find.text('Raju will be unmarked on 20 Dec 2026.'), findsOneWidget);
      expect(find.textContaining('OT ₹200 and allowances ₹225'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(recNow(h, 'e1'), isNotNull);
      await tester.tap(find.byKey(const ValueKey('att-check-e1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(recNow(h, 'e1'), isNull);
    });

    testWidgets('Absent: unmarked → absent at once; present → asks "Mark absent?"; absent → unmarked; Present on Absent switches', (
      tester,
    ) async {
      final h = await pumpTall(tester, json: rowsJson());
      await scrollTo(tester, card('e2'));
      await tester.tap(find.byKey(const ValueKey('att-absent-e2')));
      await tester.pumpAndSettle();
      expect(h.repo.state.hasLeave('e2', today), isTrue);
      expect(inCard('e2', find.text('Absent')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('att-absent-e2')));
      await tester.pumpAndSettle();
      expect(h.repo.state.hasLeave('e2', today), isFalse);
      // present → absent
      await tester.tap(find.byKey(const ValueKey('att-absent-e1')));
      await tester.pumpAndSettle();
      expect(find.text('Mark absent?'), findsOneWidget);
      expect(find.text('Raju will be marked absent on 20 Dec 2026.'), findsOneWidget);
      await tester.tap(find.text('Mark absent'));
      await tester.pumpAndSettle();
      expect(recNow(h, 'e1'), isNull);
      expect(h.repo.state.hasLeave('e1', today), isTrue);
      // Present on an Absent card switches to Present
      await tester.tap(find.byKey(const ValueKey('att-check-e1')));
      await tester.pumpAndSettle();
      expect(recNow(h, 'e1'), isNotNull);
      expect(h.repo.state.hasLeave('e1', today), isFalse);
    });

    testWidgets('locked (paid) and inactive cards ignore taps', (tester) async {
      final h = await pumpTall(tester, json: rowsJson());
      for (final e in ['e3', 'e5']) {
        e == 'e5' ? await openPaidCard(tester) : await scrollTo(tester, card(e));
        await tester.tap(find.byKey(ValueKey('att-header-$e')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('att-check-$e')), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.text('Remove attendance?'), findsNothing, reason: e);
        expect(recNow(h, e), isNotNull);
      }
    });
  });

  group('details panel', () {
    testWidgets('chips, per-day amount, preset retypes remove the override, hand-checked total ₹1,225', (tester) async {
      final h = await pumpTall(tester, json: rowsJson());
      await tester.tap(find.byKey(const ValueKey('att-more-e1')));
      await tester.pumpAndSettle();
      expect(find.text('Food ₹100'), findsOneWidget);
      expect(find.text('Vehicle ₹50'), findsOneWidget);
      expect(tester.widget<EditableText>(fieldIn('e1', 'att-allow-amt-a1')).controller.text, '150');
      // exactly ONE OT row
      expect(find.byKey(const ValueKey('att-ot-mode-e1')), findsOneWidget);
      expect(find.text('OT ₹ amount'), findsOneWidget);
      expect(find.text('OT hours'), findsNothing);
      expect(tester.widget<EditableText>(fieldIn('e1', 'att-ot-amt-e1')).controller.text, '200');
      // typing the preset removes the override
      await tester.enterText(fieldIn('e1', 'att-allow-amt-a1'), '100');
      await commit(tester);
      expect(recNow(h, 'e1')!.allowanceAmounts, isEmpty);
      expect(inCard('e1', find.text('₹1,175')), findsOneWidget);
      await tester.enterText(fieldIn('e1', 'att-allow-amt-a1'), '150');
      await commit(tester);
      expect(recNow(h, 'e1')!.allowanceAmounts, {'a1': 150});
      expect(inCard('e1', find.text('₹1,225')), findsOneWidget);
      // turn the Food chip off, on again
      await tester.tap(find.byKey(const ValueKey('att-allow-a1')));
      await tester.pumpAndSettle();
      expect(inCard('e1', find.text('₹1,075')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('att-allow-a1')));
      await tester.pumpAndSettle();
      expect(inCard('e1', find.text('₹1,075')), findsNothing);
      expect(recNow(h, 'e1')!.allowanceAmounts, isEmpty); // dropped when switched off
    });

    testWidgets('OT dropdown switches to hours: 2 h shows "= ₹200" and the total follows', (tester) async {
      final h = await pumpTall(tester, json: rowsJson());
      await tester.tap(find.byKey(const ValueKey('att-more-e1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('att-ot-mode-e1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OT hours').last);
      await tester.pumpAndSettle();
      expect(recNow(h, 'e1')!.otMode, 'hours');
      expect(find.byKey(const ValueKey('att-ot-eq')), findsNothing); // 0 h
      await tester.enterText(fieldIn('e1', 'att-ot-hrs-e1'), '2');
      await commit(tester);
      expect(recNow(h, 'e1')!.otHours, 2);
      expect(find.text('= ₹200'), findsOneWidget);
      expect(inCard('e1', find.textContaining('OT 2h')), findsOneWidget);
      expect(find.byKey(const ValueKey('att-ot-mode-e1')), findsOneWidget);
    });

    testWidgets('invalid OT text turns into 0 and the box shows 0', (tester) async {
      await pumpTall(tester, json: rowsJson());
      await tester.tap(find.byKey(const ValueKey('att-more-e1')));
      await tester.pumpAndSettle();
      await tester.enterText(fieldIn('e1', 'att-ot-amt-e1'), '.');
      await commit(tester);
      expect(tester.widget<EditableText>(fieldIn('e1', 'att-ot-amt-e1')).controller.text, '0');
    });

    testWidgets('+ Add allowance: choose Vehicle, amount 75, Add; edit and remove; Cancel closes the form', (tester) async {
      final j = rowsJson();
      (j['attendance'] as List).removeWhere((r) => r['employeeId'] == 'e1');
      (j['attendance'] as List).add(rec(today, 'e1', site: 's1'));
      final h = await pumpTall(tester, json: j);
      await tester.tap(find.byKey(const ValueKey('att-more-e1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('att-add-allow-e1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('att-add-allow-e1')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('att-extra-label')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vehicle').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(of: find.byKey(const ValueKey('att-extra-amount')), matching: find.byType(EditableText)),
        '75',
      );
      await tester.tap(find.byKey(const ValueKey('att-extra-add')));
      await tester.pumpAndSettle();
      expect(recNow(h, 'e1')!.extraAllowances.map((x) => (x.label, x.amount)), [('Vehicle', 75.0)]);
      expect(inCard('e1', find.text('₹875')), findsOneWidget);
      // edit
      final amt = find.descendant(of: find.byType(EditableText), matching: find.byType(EditableText));
      expect(amt, findsNothing);
      await tester.enterText(find.byWidgetPredicate((w) => w is EditableText && w.controller.text == '75'), '90');
      await commit(tester);
      expect(recNow(h, 'e1')!.extraAllowances.first.amount, 90);
      // cancel button of the form
      await tester.tap(find.byKey(const ValueKey('att-add-allow-e1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('att-extra-add')), findsNothing);
      // remove
      await tester.tap(find.byTooltip('Remove'));
      await tester.pumpAndSettle();
      expect(recNow(h, 'e1')!.extraAllowances, isEmpty);
    });

    testWidgets('+ Add allowance disappears after 5 extras; paid records have no editing', (tester) async {
      final j = rowsJson();
      (j['attendance'] as List).removeWhere((r) => r['employeeId'] == 'e1');
      (j['attendance'] as List).add(
        rec(
          today,
          'e1',
          extras: [
            for (var i = 1; i <= 5; i++) {'label': 'Other', 'amount': i * 10},
          ],
        ),
      );
      await pumpTall(tester, json: j);
      await tester.tap(find.byKey(const ValueKey('att-more-e1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('att-add-allow-e1')), findsNothing);
      await openPaidCard(tester);
      await tester.tap(find.byKey(const ValueKey('att-more-e5')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('att-add-allow-e5')), findsNothing);
      expect(tester.widget<EditableText>(fieldIn('e5', 'att-ot-amt-e5')).readOnly, isTrue);
    });

    testWidgets('legacy record without otMode shows OT hours', (tester) async {
      final j = rowsJson();
      (j['attendance'] as List).removeWhere((r) => r['employeeId'] == 'e1');
      (j['attendance'] as List).add(
        {...rec(today, 'e1'), 'otHours': 2}
          ..remove('otMode')
          ..remove('otAmount'),
      );
      await pumpTall(tester, json: j);
      await tester.tap(find.byKey(const ValueKey('att-more-e1')));
      await tester.pumpAndSettle();
      expect(find.text('OT hours'), findsOneWidget);
      expect(find.text('= ₹200'), findsOneWidget);
    });
  });

  group('motion and accessibility', () {
    testWidgets('reduced motion: expands and toggles without lingering animations', (tester) async {
      await pumpTall(tester, json: rowsJson(), reduced: true);
      await tester.tap(find.byKey(const ValueKey('att-more-e1')));
      await tester.pump();
      expect(find.byKey(const ValueKey('att-details-e1')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('att-more-e1')));
      await tester.pump();
      expect(find.byKey(const ValueKey('att-details-e1')), findsNothing);
    });

    testWidgets('semantics: Present / Absent are toggle buttons that name the person', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpTall(tester, json: rowsJson());
      final present = tester.getSemantics(find.byKey(const ValueKey('att-check-e1')));
      final data = present.getSemanticsData();
      expect(data.label, 'Present');
      expect(data.hint, 'Raju');
      expect(data.flagsCollection.isToggled, Tristate.isTrue);
      expect(data.flagsCollection.isButton, isTrue);
      final absent = tester.getSemantics(find.byKey(const ValueKey('att-absent-e1'))).getSemanticsData();
      expect(absent.label, 'Absent');
      expect(absent.flagsCollection.isToggled, Tristate.isFalse);
      expect(
        tester.getSemantics(find.byKey(const ValueKey('att-check-e2'))).getSemanticsData().flagsCollection.isToggled,
        Tristate.isFalse,
      );
      handle.dispose();
    });

    testWidgets('keyboard: Tab reaches the Present button and Enter ticks it', (tester) async {
      final h = await pumpTall(tester, json: rowsJson());
      bool focusedInside(Key k) {
        final ctx = FocusManager.instance.primaryFocus?.context;
        if (ctx == null) return false;
        var found = false;
        ctx.visitAncestorElements((e) {
          if (e.widget.key == k) found = true;
          return !found;
        });
        return found;
      }

      var n = 0;
      while (!focusedInside(const ValueKey('att-check-e2')) && n++ < 60) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(focusedInside(const ValueKey('att-check-e2')), isTrue, reason: 'reachable by Tab');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(recNow(h, 'e2'), isNotNull);
    });
  });
}
