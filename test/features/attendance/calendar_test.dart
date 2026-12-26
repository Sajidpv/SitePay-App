import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/features/attendance/attendance_routes.dart';

import 'att_harness.dart';

Finder key(String k) => find.byKey(ValueKey(k));

/// ST + Sam (absent on 16 Dec) + an expense and a received payment at Villa Kochi on 16 Dec.
Map<String, dynamic> calJson() {
  final j = richJson();
  (j['employees'] as List).add({'id': 'e4', 'name': 'Sam', 'dailyWage': 600, 'otRate': null, 'allowances': <dynamic>[], 'active': true});
  (j['leaves'] ??= <dynamic>[]);
  (j['leaves'] as List).add({'id': 'lv_2026-12-16_e4', 'employeeId': 'e4', 'date': '2026-12-16', 'createdAt': '2026-12-16'});
  (j['expenses'] as List).add({
    'id': 'x9', 'siteId': 's1', 'category': 'material', 'amount': 1200, 'date': '2026-12-16', 'note': '', 'billable': false, 'supplier': 'Sharma Traders', 'payMode': 'credit',
  });
  (j['siteReceipts'] as List).add({'id': 'r9', 'siteId': 's1', 'amount': 5000, 'date': '2026-12-16', 'note': '', 'kind': 'extra'});
  return j;
}

Future<AttHarness> pumpCal(WidgetTester t, {Map<String, dynamic>? json, AppLang lang = AppLang.en, bool dark = false, Size size = const Size(390, 1300), bool reduced = false}) =>
    pumpAtt(t, json: json ?? calJson(), location: attendanceLink(date: '2026-12-20', calendar: true), lang: lang, dark: dark, size: size, reduced: reduced);

void main() {
  testWidgets('month grid: title, counts per date, dots, legend, summary line', (tester) async {
    await pumpCal(tester);
    expect(find.text('Dec 2026'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);
    // 14 Dec: one worker; 16 Dec: two
    expect(find.descendant(of: key('cal-cell-2026-12-14'), matching: find.text('1')), findsWidgets);
    expect(find.descendant(of: key('cal-cell-2026-12-16'), matching: find.text('2')), findsOneWidget);
    expect(find.descendant(of: key('cal-cell-2026-12-18'), matching: find.text('1')), findsNothing);
    // legend of the sites used, in the web order (site order)
    expect(find.text('Villa Kochi'), findsOneWidget);
    expect(find.text('Shop Thrissur'), findsOneWidget);
    expect(find.text('Flat Aluva'), findsOneWidget);
    // 5 worker-days: Raju 800 x2 + Biju 700 x3 (+ 2 h OT = 175) = 3,875
    expect(find.text('Dec 2026: 5 worker-days · ₹3,875'), findsOneWidget);
  });

  testWidgets('month navigation and Today', (tester) async {
    await pumpCal(tester);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('Jan 2027'), findsOneWidget);
    expect(find.text('Jan 2027: 0 worker-days · ₹0'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('Nov 2026'), findsOneWidget);
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('Dec 2026'), findsOneWidget);
  });

  testWidgets('day sheet: present with wages, sites, expenses, payments, absent muted, totals', (tester) async {
    await pumpCal(tester);
    await tester.tap(key('cal-cell-2026-12-16'));
    await tester.pumpAndSettle();
    expect(find.text('Wed, 16 Dec 2026'), findsOneWidget);
    expect(find.text('Flat Aluva'), findsWidgets);
    expect(find.text('Wage ₹800'), findsOneWidget);
    expect(find.text('Wage ₹700 · OT 2 h = ₹175'), findsOneWidget);
    expect(find.text('Site total'), findsNWidgets(2));
    expect(find.text('Expenses on this day'), findsNWidgets(2)); // Villa Kochi (credit) + Flat Aluva (cash)
    expect(find.text('Vehicle'), findsOneWidget);
    expect(find.text('₹3,000'), findsOneWidget);
    expect(find.text('Material · Sharma Traders'), findsOneWidget);
    expect(find.text('Credit'), findsOneWidget);
    expect(find.text('Payments received on this day'), findsOneWidget);
    expect(find.text('Extra'), findsOneWidget);
    expect(find.text('Day total · 2 workers'), findsOneWidget);
    expect(find.text('₹1,675'), findsWidgets);
    expect(find.text('Absent · 1'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
    // site details expander
    await tester.tap(find.text('Site details').last); // Villa Kochi
    await tester.pumpAndSettle();
    expect(find.text('Mr Thomas'), findsOneWidget);
    expect(find.text('Kochi'), findsOneWidget);
    expect(find.text('Received so far'), findsOneWidget);
  });

  testWidgets('day sheet "Open site" goes to the site page', (tester) async {
    await pumpCal(tester);
    await tester.tap(key('cal-cell-2026-12-14'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Site details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open site'));
    await tester.pumpAndSettle();
    expect(find.text('SITE PAGE s1'), findsOneWidget);
  });

  testWidgets('empty day: message; "Open this day" jumps to the Day view of that date', (tester) async {
    final h = await pumpCal(tester);
    await tester.tap(key('cal-cell-2026-12-11'));
    await tester.pumpAndSettle();
    expect(find.text('No one is marked on this day.'), findsOneWidget);
    await tester.tap(key('cal-open-day'));
    await tester.pumpAndSettle();
    expect(find.text('Fri, 11 Dec 2026'), findsOneWidget);
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.byTooltip('Previous day'), findsOneWidget);
    expect(h.repo.state.attendance.length, 5);
  });

  testWidgets('"Close" closes the sheet without leaving the calendar', (tester) async {
    await pumpCal(tester);
    await tester.tap(key('cal-cell-2026-12-15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Dec 2026'), findsOneWidget);
  });

  testWidgets('site + staff filters (picker sheets) change counts; single staff shows ✓ and "days"', (tester) async {
    await pumpCal(tester);
    await tester.tap(find.text('Staff: All'));
    await tester.pumpAndSettle();
    expect(find.text('Old Joe'), findsNothing);
    await tester.tap(find.text('Include inactive staff'));
    await tester.pumpAndSettle();
    expect(find.text('Old Joe (Inactive)'), findsOneWidget);
    await tester.tap(find.text('Raju').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Dec 2026: 2 days · ₹1,600'), findsOneWidget);
    expect(find.descendant(of: key('cal-cell-2026-12-14'), matching: find.text('✓')), findsOneWidget);
    // add a site filter on top
    await tester.tap(find.text('Site: All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Villa Kochi').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Dec 2026: 1 day · ₹800'), findsOneWidget);
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(find.text('Dec 2026: 5 worker-days · ₹3,875'), findsOneWidget);
  });

  group('looks', () {
    for (final lang in [AppLang.en, AppLang.ml]) {
      for (final dark in [false, true]) {
        for (final w in [360.0, 390.0]) {
          testWidgets('${lang.name} dark=$dark ${w.toInt()}px: calendar + day sheet have no overflow', (tester) async {
            await pumpCal(tester, lang: lang, dark: dark, size: Size(w, 1100));
            expect(tester.takeException(), isNull);
            await tester.tap(key('cal-cell-2026-12-16'));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.byType(ListView), findsWidgets);
          });
        }
      }
    }

    testWidgets('reduced motion: month change and sheet work', (tester) async {
      await pumpCal(tester, reduced: true);
      await tester.tap(find.byTooltip('Next month'));
      await tester.pump();
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      await tester.tap(key('cal-cell-2026-12-16'));
      await tester.pumpAndSettle();
      expect(find.text('Day total · 2 workers'), findsOneWidget);
    });

    testWidgets('semantic label of a cell reads date and number of workers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpCal(tester);
      expect(find.bySemanticsLabel('16 Dec 2026, 2 workers, Unpaid'), findsOneWidget);
      expect(find.bySemanticsLabel('14 Dec 2026, 1 worker, Unpaid'), findsOneWidget);
      expect(find.bySemanticsLabel('11 Dec 2026, no one'), findsOneWidget);
      handle.dispose();
    });
  });
}
