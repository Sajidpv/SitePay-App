import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/lists.dart';
import 'package:sitepay/features/attendance/attendance_routes.dart';
import 'package:sitepay/features/attendance/view/calendar_view.dart';
import 'package:sitepay/features/attendance/viewmodel/attendance_bloc.dart';

import '../pay/pay_support.dart' show groupOf;
import 'att_harness.dart';

Finder key(String k) => find.byKey(ValueKey(k));

/// History rows (not the "Show more" button).
final histRows = find.byWidgetPredicate((w) {
  final k = w.key;
  return k is ValueKey<String> && k.value.startsWith('att-hist-20');
});

void pay(SitePayRepository repo, String empId) {
  final g = groupOf(repo, empId);
  expect(repo.markPaid(g, g.due).isOk, isTrue);
}

Future<void> openHistoryTab(WidgetTester t) async {
  await t.tap(find.text('History'));
  await t.pumpAndSettle();
}

Future<void> typeSearch(WidgetTester t, String text) async {
  await t.enterText(find.byType(TextField).first, text);
  await t.pump(const Duration(milliseconds: 300));
  await t.pumpAndSettle();
}

/// [n] paid days of Raju, one per day going back from 30 Nov 2026.
Map<String, dynamic> manyPaid(int n) {
  final j = stJson();
  final dates = [
    for (var i = 0; i < n; i++) DateTime.utc(2026, 11, 30 - i).toIso8601String().substring(0, 10),
  ];
  j['attendance'] = [for (final d in dates) rec(d, 'e1', payoutId: 'p1')];
  j['payouts'] = [payoutJson('p1', 'e1', [for (final d in dates) '${d}_e1'])];
  return j;
}

void main() {
  testWidgets('paying moves the card to History; undoing the payout brings it back', (tester) async {
    final h = await pumpAtt(tester, location: attendanceLink(date: '2026-12-16'), size: const Size(390, 1500));
    expect(key('att-card-e1'), findsOneWidget);
    expect(key('att-card-e2'), findsOneWidget);
    expect(key('att-paid-note'), findsNothing);

    pay(h.repo, 'e1');
    await tester.pumpAndSettle();
    expect(key('att-card-e1'), findsNothing);
    expect(key('att-card-e2'), findsOneWidget);
    expect(key('att-paid-note'), findsOneWidget);

    await tester.tap(key('att-paid-note'));
    await tester.pumpAndSettle();
    expect(key('att-hist-2026-12-16_e1'), findsOneWidget);
    expect(key('att-hist-2026-12-16_e2'), findsNothing);
    expect(find.textContaining('Paid on: '), findsWidgets);

    h.repo.undoPayout(h.repo.state.payouts.single.id);
    await tester.pumpAndSettle();
    expect(histRows, findsNothing);
    expect(find.textContaining('No paid attendance yet.'), findsOneWidget);
    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();
    expect(key('att-card-e1'), findsOneWidget);
    expect(key('att-card-e2'), findsOneWidget);
    expect(key('att-paid-note'), findsNothing);
  });

  testWidgets('everyone paid that day: message, See History opens History', (tester) async {
    final h = await pumpAtt(tester, location: attendanceLink(date: '2026-12-16'), size: const Size(390, 1500));
    pay(h.repo, 'e1');
    pay(h.repo, 'e2');
    await tester.pumpAndSettle();
    expect(key('att-card-e1'), findsNothing);
    expect(key('att-card-e2'), findsNothing);
    expect(find.text('Everyone marked on this day is paid.'), findsOneWidget);
    await tester.tap(find.text('See History'));
    await tester.pumpAndSettle();
    expect(key('att-hist-2026-12-16_e1'), findsOneWidget);
    expect(key('att-hist-2026-12-16_e2'), findsOneWidget);
  });

  group('bloc', () {
    test('day stats cover only unpaid people', () async {
      final repo = await openRepo(stJson());
      pay(repo, 'e1');
      final bloc = AttendanceBloc(repo, date: '2026-12-16');
      addTearDown(bloc.close);
      final open = bloc.state.openDay;
      expect(open.recs.map((r) => r.employeeId), ['e2']);
      expect(open.dayTotal, 875); // Biju 700 + 2h OT
      expect(open.activeCount, 1);
      expect(open.emps.map((e) => e.id), ['e2']);
      expect(open.nUnmarked, 0);
      expect(bloc.state.nPaidDay, 1);
    });

    test('unmarked does not count the paid person', () async {
      final repo = await openRepo(stJson());
      pay(repo, 'e1');
      // 14 Dec: only Raju worked (now paid), Biju is unmarked
      final bloc = AttendanceBloc(repo, date: '2026-12-14');
      addTearDown(bloc.close);
      final open = bloc.state.openDay;
      expect(open.recs, isEmpty);
      expect(open.dayTotal, 0);
      expect(open.activeCount, 1);
      expect(open.nUnmarked, 1);
      expect(open.allEmps.map((e) => e.id), ['e2']);
    });

    test('calendar and day detail keep paid records, marked as paid', () async {
      final j = stJson();
      j['leaves'] = [
        {'id': 'lv_2026-12-14_e2', 'employeeId': 'e2', 'date': '2026-12-14', 'createdAt': '2026-12-14'},
      ];
      final repo = await openRepo(j);
      final bloc = AttendanceBloc(repo, date: '2026-12-16', calendar: true);
      addTearDown(bloc.close);
      CalendarCell cell(String ds) => bloc.state.calendar.cells.firstWhere((c) => c.ds == ds);
      expect(bloc.state.calendar.n, 5);
      expect(CellPay.of(cell('2026-12-14')), CellPay.unpaid);

      pay(repo, 'e1');
      await pumpEventQueue();
      // paying hides nothing: the days only change colour
      expect(bloc.state.calendar.n, 5);
      expect(CellPay.of(cell('2026-12-14')), CellPay.paid);
      expect((cell('2026-12-16').n, cell('2026-12-16').nPaid), (2, 1));
      expect(CellPay.of(cell('2026-12-16')), CellPay.partly);
      expect(CellPay.of(cell('2026-12-15')), CellPay.unpaid);
      expect(CellPay.of(cell('2026-12-11')), CellPay.none);

      final d16 = bloc.dayDetailFor('2026-12-16');
      expect(d16.nWork, 2);
      expect(d16.total, 1675);
      final d14 = bloc.dayDetailFor('2026-12-14');
      expect(d14.nWork, 1);
      expect(d14.absent.map((e) => e.id), ['e2']);
    });
  });

  testWidgets('Calendar tells paid, unpaid and partly paid days apart', (tester) async {
    final h = await pumpAtt(tester, location: attendanceLink(date: '2026-12-16', calendar: true), size: const Size(390, 1500));
    pay(h.repo, 'e1');
    await tester.pumpAndSettle();
    BoxDecoration deco(String ds) => tester.widget<AnimatedContainer>(find.ancestor(of: find.byKey(ValueKey('cal-cell-$ds')), matching: find.byType(AnimatedContainer)).first).decoration! as BoxDecoration;
    expect(deco('2026-12-14').color, isNot(deco('2026-12-15').color));
    expect(deco('2026-12-16').gradient, isNotNull);
    expect(find.byKey(const ValueKey('cal-pay-legend')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cal-cell-2026-12-16')));
    await tester.pumpAndSettle();
    expect(find.text('Paid'), findsNWidgets(2)); // legend + Raju
    expect(find.text('Unpaid'), findsNWidgets(2)); // legend + Biju
  });

  group('History', () {
    testWidgets('empty state when nothing is paid', (tester) async {
      await pumpAtt(tester, size: const Size(390, 1500));
      await openHistoryTab(tester);
      expect(find.text('No paid attendance yet. Days move here when their wages are marked paid.'), findsOneWidget);
      expect(histRows, findsNothing);
    });

    testWidgets('newest day first, then by name; search filters after 300 ms', (tester) async {
      final h = await pumpAtt(tester, size: const Size(390, 1500));
      pay(h.repo, 'e1');
      pay(h.repo, 'e2');
      await tester.pumpAndSettle();
      await openHistoryTab(tester);
      expect(histRows, findsNWidgets(5));
      double y(String id) => tester.getTopLeft(key('att-hist-$id')).dy;
      final order = ['2026-12-17_e2', '2026-12-16_e2', '2026-12-16_e1', '2026-12-15_e2', '2026-12-14_e1'];
      for (var i = 1; i < order.length; i++) {
        expect(y(order[i - 1]), lessThan(y(order[i])), reason: '${order[i - 1]} above ${order[i]}');
      }

      await typeSearch(tester, 'raj');
      expect(histRows, findsNWidgets(2));
      expect(key('att-hist-2026-12-16_e1'), findsOneWidget);
      expect(key('att-hist-2026-12-16_e2'), findsNothing);
      expect(find.text('Showing 2 of 2'), findsOneWidget);

      await typeSearch(tester, 'zzz');
      expect(histRows, findsNothing);
      expect(find.text('Nothing matches these filters'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(histRows, findsNWidgets(5));
    });

    testWidgets('Show more appears above 50 records and loads the rest', (tester) async {
      await pumpAtt(tester, json: manyPaid(55), size: const Size(390, 1500));
      await openHistoryTab(tester);
      expect(histRows, findsNWidgets(50));
      expect(find.text('Showing 50 of 55'), findsOneWidget);
      await tester.ensureVisible(key('att-hist-more'));
      await tester.pumpAndSettle();
      await tester.tap(key('att-hist-more'));
      await tester.pumpAndSettle();
      expect(histRows, findsNWidgets(55));
      expect(find.text('Showing 55 of 55'), findsOneWidget);
      expect(key('att-hist-more'), findsNothing);
    });

    testWidgets('no Show more at exactly 50', (tester) async {
      await pumpAtt(tester, json: manyPaid(50), size: const Size(390, 1500));
      await openHistoryTab(tester);
      expect(histRows, findsNWidgets(50));
      expect(key('att-hist-more'), findsNothing);
    });

    testWidgets('Malayalam, dark, 360 px: no overflow', (tester) async {
      final h = await pumpAtt(
        tester,
        json: richJson(),
        location: attendanceLink(date: '2026-12-16'),
        lang: AppLang.ml,
        dark: true,
        size: const Size(360, 1500),
      );
      pay(h.repo, 'e1');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(key('att-paid-note'));
      await tester.pumpAndSettle();
      expect(key('att-hist-2026-12-16_e1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
