import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/domain/home.dart';
import 'package:sitepay/features/attendance/viewmodel/daily_prompt_bloc.dart';

import 'att_harness.dart';

const today = '2026-12-20';
Finder key(String k) => find.byKey(ValueKey(k));

String summary(WidgetTester t) => t.widget<Text>(key('prompt-summary')).data!;

void main() {
  group('shouldPrompt rules (domain + seen-today flag)', () {
    test('counts leaves; false with no active staff, when all marked, or seen today', () async {
      final repo = await openRepo(richJson());
      expect(shouldPrompt(repo.state, seenToday: false), isTrue);
      expect(shouldPrompt(repo.state, seenToday: true), isFalse);
      repo.toggleAttendance(empId: 'e1', date: today);
      expect(shouldPrompt(repo.state, seenToday: false), isTrue); // Biju still unmarked
      repo.markLeave(empId: 'e2', date: today);
      expect(shouldPrompt(repo.state, seenToday: false), isFalse); // present + absent = everybody marked
      expect(DailyPromptBloc.shouldShow(repo), isFalse);
      final none = await openRepo({...stJson(), 'employees': <dynamic>[], 'attendance': <dynamic>[]});
      expect(shouldPrompt(none.state, seenToday: false), isFalse);
    });

    test('the repository flag marks the prompt seen for today', () async {
      final repo = await openRepo(richJson());
      expect(DailyPromptBloc.shouldShow(repo), isTrue);
      await repo.markPromptSeen();
      expect(repo.promptSeenToday, isTrue);
      expect(DailyPromptBloc.shouldShow(repo), isFalse);
    });
  });

  group('DailyPromptBloc', () {
    test('site selector defaults to No site, falls back when the site closes, ticks use it', () async {
      final repo = await openRepo(richJson());
      final b = DailyPromptBloc(repo);
      addTearDown(b.close);
      expect(b.state.siteId, '');
      expect(b.state.openSites.map((s) => s.id), ['s1', 's2']);
      b.add(const PromptSiteChanged('s3')); // on hold
      await pumpEventQueue();
      expect(b.state.siteId, '');
      b.add(const PromptSiteChanged('s2'));
      b.add(const PromptPresentTapped('e1'));
      await pumpEventQueue();
      expect(repo.state.attendance.firstWhere((r) => r.date == today && r.employeeId == 'e1').siteId, 's2');
      expect(b.state.present, 1);
      expect(b.state.rec('e1')!.siteId, 's2');
    });

    test('✕ marks absent / clears; present → absent confirms; counts', () async {
      final repo = await openRepo(richJson());
      final b = DailyPromptBloc(repo);
      addTearDown(b.close);
      b.add(const PromptAbsentTapped('e2'));
      await pumpEventQueue();
      expect((b.state.present, b.state.absent), (0, 1));
      b.add(const PromptPresentTapped('e2')); // Present on an Absent row switches
      await pumpEventQueue();
      expect((b.state.present, b.state.absent), (1, 0));
      b.add(const PromptAbsentTapped('e2')); // present → absent: asks
      await pumpEventQueue();
      expect(b.state.confirm, isNotNull);
      b.add(const PromptConfirmDismissed());
      await pumpEventQueue();
      expect(b.state.present, 1);
      b.add(const PromptAbsentTapped('e2'));
      b.add(const PromptConfirmAccepted());
      await pumpEventQueue();
      expect((b.state.present, b.state.absent), (0, 1));
      b.add(const PromptAbsentTapped('e2'));
      await pumpEventQueue();
      expect(b.state.absent, 0);
    });
  });

  group('sheet', () {
    testWidgets('opens at app start with date, site selector (No site), every active employee, counts', (tester) async {
      await pumpPrompt(tester, json: richJson());
      expect(find.text('Today’s attendance'), findsOneWidget);
      expect(find.text('Sun, 20 Dec 2026'), findsOneWidget);
      expect(find.text('Working at'), findsOneWidget);
      expect(find.text('No site'), findsOneWidget);
      expect(find.text('Raju'), findsOneWidget);
      expect(find.text('Biju'), findsOneWidget);
      expect(find.text('Old Joe'), findsNothing);
      expect(summary(tester), '0 present');
      expect(find.text('Later'), findsOneWidget);
      expect(find.text('Open full attendance'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('tick + ✕ per employee, "{n} present · {n} absent", paid row locked, other-site note', (tester) async {
      final j = richJson();
      (j['attendance'] as List)
        ..add(rec(today, 'e1', site: 's1'))
        ..add(rec(today, 'e2', site: 's2', payoutId: 'p9'));
      (j['payouts'] as List).add(payoutJson('p9', 'e2', ['${today}_e2']));
      await pumpPrompt(tester, json: {...j, 'employees': [...(j['employees'] as List), {'id': 'e4', 'name': 'Sam', 'dailyWage': 600, 'otRate': null, 'allowances': <dynamic>[], 'active': true}]});
      expect(summary(tester), '2 present');
      expect(find.text('At Villa Kochi'), findsOneWidget); // raju's site differs from the selector
      expect(find.descendant(of: key('prompt-row-e2'), matching: find.text('Paid')), findsOneWidget);
      expect(key('prompt-absent-e2'), findsNothing);
      await tester.tap(key('prompt-absent-e4'));
      await tester.pumpAndSettle();
      expect(summary(tester), '2 present · 1 absent');
      expect(find.descendant(of: key('prompt-row-e4'), matching: find.text('Absent')), findsOneWidget);
      await tester.tap(key('prompt-check-e4'));
      await tester.pumpAndSettle();
      expect(summary(tester), '3 present');
    });

    testWidgets('ticking in the sheet uses the chosen "Working at" site', (tester) async {
      final h = await pumpPrompt(tester, json: richJson());
      await tester.tap(key('prompt-site'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Shop Thrissur').last);
      await tester.pumpAndSettle();
      await tester.tap(key('prompt-check-e1'));
      await tester.pumpAndSettle();
      expect(h.repo.state.attendance.firstWhere((r) => r.employeeId == 'e1' && r.date == today).siteId, 's2');
    });

    testWidgets('un-ticking asks first', (tester) async {
      final h = await pumpPrompt(tester, json: richJson());
      await tester.tap(key('prompt-check-e1'));
      await tester.pumpAndSettle();
      await tester.tap(key('prompt-check-e1'));
      await tester.pumpAndSettle();
      expect(find.text('Remove attendance?'), findsOneWidget);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(h.repo.state.attendance.where((r) => r.date == today), isEmpty);
      await tester.tap(key('prompt-check-e1'));
      await tester.pumpAndSettle();
      await tester.tap(key('prompt-absent-e1'));
      await tester.pumpAndSettle();
      expect(find.text('Mark absent?'), findsOneWidget);
    });

    testWidgets('no active sites: note instead of the selector', (tester) async {
      final j = richJson();
      for (final s in j['sites'] as List) {
        s['status'] = 'completed';
      }
      await pumpPrompt(tester, json: j);
      expect(find.text('No active sites. Ticks will have no site.'), findsOneWidget);
      expect(find.text('Working at'), findsNothing);
    });

    testWidgets('Later / Done / back all mark the prompt seen; it shows once per day', (tester) async {
      final h = await pumpPrompt(tester, json: richJson());
      expect(h.repo.promptSeenToday, isFalse);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(find.text('Today’s attendance'), findsNothing);
      expect(h.repo.promptSeenToday, isTrue);
      expect(h.store.data['sitepay_prompt_date'], today);
      // the next app start does not show it again today
      final h2 = await pumpPrompt(tester, json: richJson(), extra: {'sitepay_prompt_date': today});
      expect(find.text('Today’s attendance'), findsNothing);
      expect(h2.repo.promptSeenToday, isTrue);
      // …but a stale flag (yesterday) does
      await pumpPrompt(tester, json: richJson(), extra: {'sitepay_prompt_date': '2026-12-19'});
      expect(find.text('Today’s attendance'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Today’s attendance'), findsNothing);
    });

    testWidgets('not shown when everybody is marked, with no staff, or during the first-run tour', (tester) async {
      final all = richJson();
      (all['attendance'] as List).addAll([rec(today, 'e1'), rec(today, 'e2')]);
      await pumpPrompt(tester, json: all);
      expect(find.text('Today’s attendance'), findsNothing);
      await pumpPrompt(tester, json: {...stJson(), 'employees': <dynamic>[], 'attendance': <dynamic>[]});
      expect(find.text('Today’s attendance'), findsNothing);
      final empty = <String, dynamic>{'version': 1, 'sites': <dynamic>[], 'employees': <dynamic>[]};
      await pumpPrompt(tester, json: empty, setupDone: false);
      expect(find.text('Today’s attendance'), findsNothing);
    });

    testWidgets('only offered once per app run even if the host is rebuilt', (tester) async {
      final h = await pumpPrompt(tester, json: richJson());
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      h.router.go('/attendance');
      await tester.pumpAndSettle();
      h.router.go('/');
      await tester.pumpAndSettle();
      expect(find.text('Today’s attendance'), findsNothing);
    });

    testWidgets('"Open full attendance" goes to the Attendance tab on today with the chosen site', (tester) async {
      final h = await pumpPrompt(tester, json: richJson());
      await tester.tap(key('prompt-site'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Villa Kochi').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open full attendance'));
      await tester.pumpAndSettle();
      expect(h.repo.promptSeenToday, isTrue);
      expect(find.text('Sun, 20 Dec 2026'), findsOneWidget);
      expect(find.descendant(of: find.byType(Scrollable).first, matching: find.text('Villa Kochi')), findsWidgets);
      expect(find.text('Site for new ticks'), findsOneWidget);
    });

    for (final lang in [AppLang.en, AppLang.ml]) {
      for (final dark in [false, true]) {
        testWidgets('${lang.name} dark=$dark at 360px: no overflow', (tester) async {
          final j = richJson();
          (j['employees'] as List)[1]['name'] = 'അബ്ദുൽ റഹ്മാൻ കുട്ടി മേനോൻ';
          (j['attendance'] as List).add(rec(today, 'e1', site: 's1'));
          await pumpPrompt(tester, json: j, lang: lang, dark: dark, size: const Size(360, 780));
          expect(tester.takeException(), isNull);
          expect(find.byKey(const ValueKey('prompt-summary')), findsOneWidget);
        });
      }
    }
  });
}
