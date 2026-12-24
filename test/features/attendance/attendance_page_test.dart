import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show DropdownButtonFormField, TextField;
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/features/attendance/attendance_routes.dart';

import 'att_harness.dart';

const today = '2026-12-20';

Finder key(String k) => find.byKey(ValueKey(k));
Finder statValue(String k) => find.descendant(of: key(k), matching: find.byType(Text));

String statText(WidgetTester t, String k) =>
    t.widgetList<Text>(statValue(k)).map((x) => x.data ?? x.textSpan?.toPlainText() ?? '').join('|');

Future<void> typeSearch(WidgetTester t, String text) async {
  await t.enterText(find.byType(TextField).first, text);
  await t.pump(const Duration(milliseconds: 300));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Day / Calendar switch, prev / next day with accessible labels, stats follow the date', (tester) async {
    await pumpAtt(tester, size: const Size(390, 1500));
    expect(find.text('Day'), findsOneWidget);
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('Sun, 20 Dec 2026'), findsOneWidget);
    expect(find.byTooltip('Previous day'), findsOneWidget);
    expect(find.byTooltip('Next day'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous day'));
    await tester.pumpAndSettle();
    expect(find.text('Sat, 19 Dec 2026'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('Previous day'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Wed, 16 Dec 2026'), findsOneWidget);
    // 16 Dec ST: Raju 800 + Biju 700 + 2h OT of Biju (700/8 x 2 = 175)
    expect(statText(tester, 'att-stat-present'), contains('2'));
    expect(find.text('₹1,675'), findsWidgets);
    await tester.tap(find.byTooltip('Next day'));
    await tester.pumpAndSettle();
    expect(find.text('Thu, 17 Dec 2026'), findsOneWidget);
  });

  testWidgets('date picker', (tester) async {
    final h = await pumpAtt(tester, size: const Size(390, 1500));
    await tester.tap(key('att-date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('16'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Wed, 16 Dec 2026'), findsOneWidget);
    expect(h.repo.state.attendance.length, 5);
  });

  group('site for new ticks', () {
    testWidgets('defaults to No site, only active sites are offered, and prefills every card pill', (tester) async {
      final h = await pumpAtt(tester, json: richJson(), size: const Size(390, 1500));
      expect(find.descendant(of: find.byType(DropdownButtonFormField<String>), matching: find.text('No site')), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      expect(find.text('Villa Kochi'), findsOneWidget);
      expect(find.text('Shop Thrissur'), findsOneWidget);
      expect(find.text('Flat Aluva'), findsNothing); // on hold
      await tester.tap(find.text('Shop Thrissur'));
      await tester.pumpAndSettle();
      expect(find.descendant(of: key('att-site-e1'), matching: find.text('Shop Thrissur')), findsOneWidget);
      expect(find.descendant(of: key('att-site-e2'), matching: find.text('Shop Thrissur')), findsOneWidget);
      await tester.tap(key('att-check-e1'));
      await tester.pumpAndSettle();
      expect(h.repo.state.attendance.firstWhere((r) => r.date == today && r.employeeId == 'e1').siteId, 's2');
    });

    testWidgets('nothing is ticked at a site by itself: ticking with the default stores no site', (tester) async {
      final h = await pumpAtt(tester, json: richJson(), size: const Size(390, 1500));
      await tester.tap(key('att-check-e2'));
      await tester.pumpAndSettle();
      expect(h.repo.state.attendance.firstWhere((r) => r.date == today && r.employeeId == 'e2').siteId, isNull);
    });
  });

  group('stat tiles and animated totals', () {
    testWidgets('Present x/active, Day total, Absent, Unmarked update as cards change', (tester) async {
      await pumpAtt(tester, json: richJson(), size: const Size(390, 1500));
      expect(statText(tester, 'att-stat-present'), contains('0'));
      expect(statText(tester, 'att-stat-present'), contains(' / 2'));
      expect(find.descendant(of: key('att-stat-total'), matching: find.text('₹0')), findsOneWidget);
      expect(find.descendant(of: key('att-stat-unmarked'), matching: find.text('2')), findsOneWidget);
      await tester.tap(key('att-check-e1'));
      await tester.pumpAndSettle();
      await tester.tap(key('att-absent-e2'));
      await tester.pumpAndSettle();
      expect(statText(tester, 'att-stat-present'), contains('1'));
      expect(find.descendant(of: key('att-stat-total'), matching: find.text('₹800')), findsOneWidget);
      expect(find.descendant(of: key('att-stat-absent'), matching: find.text('1')), findsOneWidget);
      expect(find.descendant(of: key('att-stat-unmarked'), matching: find.text('0')), findsOneWidget);
    });
  });

  group('filters', () {
    Map<String, dynamic> marked() {
      final j = richJson();
      (j['attendance'] as List).add(rec(today, 'e1', site: 's1'));
      (j['leaves'] ??= <dynamic>[]);
      (j['leaves'] as List).add({'id': 'lv_${today}_e2', 'employeeId': 'e2', 'date': today, 'createdAt': today});
      return j;
    }

    testWidgets('search + Show + site combine; "{n} of {total} shown"; Clear all', (tester) async {
      await pumpAtt(tester, json: marked(), size: const Size(390, 1500));
      expect(find.text('2 of 2 shown'), findsOneWidget);
      await typeSearch(tester, 'bij');
      expect(find.text('1 of 2 shown'), findsOneWidget);
      expect(find.text('Raju'), findsNothing);
      expect(find.text('Biju'), findsOneWidget);
      expect(find.text('Search: bij'), findsOneWidget); // active pill
      // Show: Present
      await tester.tap(find.text('Show: All'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Present').last);
      await tester.pumpAndSettle();
      expect(find.text('Show: Present'), findsNWidgets(2)); // chip + active pill
      expect(find.text('Nothing matches these filters'), findsOneWidget);
      expect(find.text('0 of 2 shown'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('2 of 2 shown'), findsOneWidget);
      expect(find.text('Raju'), findsOneWidget);
      expect(find.text('Clear all'), findsNothing);
    });

    testWidgets('Marked at (site) filter sheet: pick a site, "No site", Select all / None, remove pill', (tester) async {
      await pumpAtt(tester, json: marked(), size: const Size(390, 1500));
      await tester.tap(find.text('Marked at: All'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing ticked = all sites.'), findsOneWidget);
      expect(find.text('Flat Aluva · On hold'), findsOneWidget);
      await tester.tap(find.text('Shop Thrissur').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('None'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Villa Kochi').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Marked at: Villa Kochi'), findsWidgets);
      expect(find.text('1 of 2 shown'), findsOneWidget);
      await tester.tap(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Remove filter').first);
      await tester.pumpAndSettle();
      expect(find.text('2 of 2 shown'), findsOneWidget);
    });

    testWidgets('filters also work with reduced motion', (tester) async {
      await pumpAtt(tester, json: marked(), size: const Size(390, 1500), reduced: true);
      await typeSearch(tester, 'raj');
      expect(find.text('1 of 2 shown'), findsOneWidget);
      await tester.tap(find.text('Clear all'));
      await tester.pumpAndSettle();
      expect(find.text('2 of 2 shown'), findsOneWidget);
    });
  });

  group('empty states', () {
    testWidgets('no staff: message, Go to Staff, no add button', (tester) async {
      final j = stJson();
      j['employees'] = <dynamic>[];
      j['attendance'] = <dynamic>[];
      await pumpAtt(tester, json: j);
      expect(find.text('Add your staff first.'), findsOneWidget);
      expect(key('att-add-fab'), findsNothing);
      await tester.tap(find.text('Go to Staff'));
      await tester.pumpAndSettle();
      expect(find.text('STAFF PAGE'), findsOneWidget);
    });

    testWidgets('all staff inactive', (tester) async {
      final j = stJson();
      for (final e in j['employees'] as List) {
        e['active'] = false;
      }
      j['attendance'] = <dynamic>[];
      await pumpAtt(tester, json: j);
      expect(find.text('All staff are inactive.'), findsOneWidget);
      expect(find.text('Go to Staff'), findsOneWidget);
    });
  });

  group('Add attendance (floating button + sheet)', () {
    testWidgets('picker, date, normal card; ticking inside the sheet saves and expands', (tester) async {
      final h = await pumpAtt(tester, json: richJson(), size: const Size(390, 1000));
      expect(key('att-add-fab'), findsOneWidget);
      await tester.tap(key('att-add-fab'));
      await tester.pumpAndSettle();
      expect(find.text('Add attendance'), findsNWidgets(2)); // button + sheet title
      expect(find.text('Select employee'), findsOneWidget);
      expect(find.text('Old Joe'), findsNothing); // active staff only
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Biju').last);
      await tester.pumpAndSettle();
      expect(find.text('Sun, 20 Dec 2026'), findsWidgets);
      // normal card inside the sheet
      final check = find.byKey(const ValueKey('att-check-e2')).last;
      await tester.tap(check);
      await tester.pumpAndSettle();
      expect(h.repo.state.attendance.any((r) => r.date == today && r.employeeId == 'e2'), isTrue);
      expect(find.text('OT ₹ amount'), findsWidgets); // panel auto-opened
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Select employee'), findsNothing);
    });

    testWidgets('can mark a leave for another date', (tester) async {
      final h = await pumpAtt(tester, json: richJson(), size: const Size(390, 1000));
      await tester.tap(key('att-add-fab'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Raju').last);
      await tester.pumpAndSettle();
      await tester.tap(key('add-att-date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Tue, 15 Dec 2026'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('att-absent-e1')).last);
      await tester.pumpAndSettle();
      expect(h.repo.state.hasLeave('e1', '2026-12-15'), isTrue);
    });

    testWidgets('no active staff in the sheet', (tester) async {
      final j = richJson();
      for (final e in j['employees'] as List) {
        e['active'] = false;
      }
      (j['attendance'] as List).add(rec(today, 'e1'));
      await pumpAtt(tester, json: j, size: const Size(390, 1000));
      await tester.tap(key('att-add-fab'));
      await tester.pumpAndSettle();
      expect(find.text('Add your staff first.'), findsOneWidget);
    });
  });

  group('deep links', () {
    testWidgets('/attendance?date= opens that day', (tester) async {
      await pumpAtt(
        tester,
        location: attendanceLink(date: '2026-12-16'),
        size: const Size(390, 1500),
      );
      expect(find.text('Wed, 16 Dec 2026'), findsOneWidget);
      expect(statText(tester, 'att-stat-present'), contains('2'));
    });

    testWidgets('?site= preselects "Site for new ticks"; a bad date falls back to today; ?view=cal', (tester) async {
      await pumpAtt(tester, location: '/attendance?site=s2&date=2026-99-99', size: const Size(390, 1500));
      expect(find.text('Sun, 20 Dec 2026'), findsOneWidget);
      expect(find.descendant(of: find.byType(DropdownButtonFormField<String>), matching: find.text('Shop Thrissur')), findsOneWidget);
      expect(attendanceLink(date: '2026-12-16', siteId: 's1', calendar: true), '/attendance?date=2026-12-16&site=s1&view=cal');
      expect(attendanceLink(), '/attendance');
    });

    testWidgets('?view=cal opens the calendar of that month', (tester) async {
      await pumpAtt(
        tester,
        location: attendanceLink(date: '2026-11-05', calendar: true),
        size: const Size(390, 1500),
      );
      expect(find.text('Nov 2026'), findsOneWidget);
    });

    testWidgets('opening the same page again with another date re-seeds it', (tester) async {
      final h = await pumpAtt(tester, size: const Size(390, 1500));
      expect(find.text('Sun, 20 Dec 2026'), findsOneWidget);
      h.router.go(attendanceLink(date: '2026-12-14'));
      await tester.pumpAndSettle();
      expect(find.text('Mon, 14 Dec 2026'), findsOneWidget);
    });
  });

  testWidgets('Malayalam day view at 360 px (dark) has no overflow and shows translated texts', (tester) async {
    await pumpAtt(tester, json: richJson(), lang: AppLang.ml, dark: true, size: const Size(360, 1500));
    expect(find.text('സൈറ്റ് ഇല്ല'), findsWidgets);
    expect(find.text('ദിവസം'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
