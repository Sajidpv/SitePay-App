import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/data/models/attendance.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/calc.dart';
import 'package:sitepay/features/attendance/viewmodel/attendance_bloc.dart';

import 'att_harness.dart';

const today = '2026-12-20';

void main() {
  late SitePayRepository repo;
  Future<AttendanceBloc> make(Map<String, dynamic> j, {String? date, String? siteId, bool calendar = false}) async {
    repo = await openRepo(j);
    final b = AttendanceBloc(repo, date: date, siteId: siteId, calendar: calendar);
    addTearDown(b.close);
    return b;
  }

  Future<void> settle() => pumpEventQueue();

  group('initial state', () {
    test('today, Day view, default site is "No site" and never auto-selected', () async {
      final b = await make(richJson());
      expect(b.state.date, today);
      expect(b.state.view, AttView.day);
      expect(b.state.topSite, '');
      expect(b.state.siteEff, '');
      expect(b.state.openSites.map((s) => s.id), ['s1', 's2']); // s3 is on hold
      expect(b.state.day.activeCount, 2);
      expect(b.state.day.allEmps.map((e) => e.id), ['e1', 'e2']); // Old Joe has no mark
      expect(b.state.expanded, isEmpty);
    });

    test('a site that is no longer open falls back to No site', () async {
      final b = await make(richJson(), siteId: 's3');
      expect(b.state.topSite, 's3');
      expect(b.state.siteEff, '');
    });

    test('deep link date / invalid date / calendar view', () async {
      expect((await make(richJson(), date: '2026-12-16')).state.date, '2026-12-16');
      expect((await make(richJson(), date: '2026-02-30')).state.date, today);
      final c = await make(richJson(), date: '2026-11-05', calendar: true);
      expect(c.state.view, AttView.calendar);
      expect((c.state.calYear, c.state.calMonth), (2026, 11));
    });
  });

  group('Present toggle', () {
    blocTest<AttendanceBloc, AttendanceState>(
      'tick with no top site stores a record with no site and otMode amount',
      build: () => AttendanceBloc(repo),
      setUp: () async => repo = await openRepo(richJson()),
      act: (b) => b.add(const AttPresentTapped('e1', today, '')),
      verify: (b) {
        final r = recOf(repo, today, 'e1') as AttendanceRecord;
        expect(r.id, '${today}_e1');
        expect(r.siteId, isNull);
        expect(r.otMode, 'amount');
        expect(r.otAmount, 0);
        expect(b.state.day.recs.length, 1);
        expect(b.state.day.nUnmarked, 1);
      },
    );

    test('top site is used for a new tick; a card picked site only affects that card', () async {
      final b = await make(richJson());
      b.add(const AttTopSiteChanged('s1'));
      b.add(const AttPresentTapped('e1', today, 's1'));
      b.add(const AttCardSiteChanged('e2', today, 's1', 's2')); // e2 not ticked yet: remembered
      await settle();
      expect(b.state.ownSites['e2']!.site, 's2');
      b.add(const AttPresentTapped('e2', today, 's1'));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).siteId, 's1');
      expect((recOf(repo, today, 'e2') as AttendanceRecord).siteId, 's2');
    });

    test('with no top site, picking a site on one card assigns only that card', () async {
      final b = await make(richJson());
      b.add(const AttCardSiteChanged('e1', today, '', 's2'));
      b.add(const AttPresentTapped('e1', today, ''));
      b.add(const AttPresentTapped('e2', today, ''));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).siteId, 's2');
      expect((recOf(repo, today, 'e2') as AttendanceRecord).siteId, isNull);
      expect(b.state.topSite, '');
    });

    test('a card pick is forgotten when the top selector changes', () async {
      final b = await make(richJson());
      b.add(const AttCardSiteChanged('e1', today, '', 's2'));
      b.add(const AttTopSiteChanged('s1'));
      b.add(const AttPresentTapped('e1', today, 's1'));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).siteId, 's1');
    });

    test('ticked cards can be re-sited, back to No site too', () async {
      final b = await make(richJson());
      b.add(const AttPresentTapped('e1', today, ''));
      b.add(const AttCardSiteChanged('e1', today, '', 's1'));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).siteId, 's1');
      b.add(const AttCardSiteChanged('e1', today, '', ''));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).siteId, isNull);
    });

    test('un-ticking asks "Remove attendance?" first; Cancel keeps it, Remove deletes it', () async {
      final b = await make(richJson());
      b.add(const AttPresentTapped('e1', today, ''));
      await settle();
      b.add(const AttPresentTapped('e1', today, ''));
      await settle();
      expect(b.state.confirm?.kind, ConfirmKind.remove);
      expect(b.state.confirm?.name, 'Raju');
      expect(b.state.confirm?.date, today);
      expect(b.state.confirm?.hasExtras, isFalse);
      expect(recOf(repo, today, 'e1'), isNotNull);
      b.add(const AttConfirmDismissed());
      await settle();
      expect(b.state.confirm, isNull);
      expect(recOf(repo, today, 'e1'), isNotNull);
      b.add(const AttPresentTapped('e1', today, ''));
      b.add(const AttConfirmAccepted());
      await settle();
      expect(recOf(repo, today, 'e1'), isNull);
      expect(b.state.confirm, isNull);
    });

    test('the confirmation carries the OT and allowance money that would be lost', () async {
      final j = richJson();
      (j['attendance'] as List).add(rec(today, 'e1', allow: ['a1'], amts: {'a1': 150}, otAmount: 200));
      final b = await make(j);
      b.add(const AttPresentTapped('e1', today, ''));
      await settle();
      expect(b.state.confirm!.ot, 200);
      expect(b.state.confirm!.allow, 150);
      expect(b.state.confirm!.hasExtras, isTrue);
    });

    test('tapping Present on an Absent card switches to Present and drops the leave', () async {
      final b = await make(richJson());
      b.add(const AttAbsentTapped('e1', today, ''));
      await settle();
      expect(repo.state.hasLeave('e1', today), isTrue);
      expect(b.state.leaveFor('e1', today), isTrue);
      b.add(const AttPresentTapped('e1', today, ''));
      await settle();
      expect(repo.state.hasLeave('e1', today), isFalse);
      expect(recOf(repo, today, 'e1'), isNotNull);
      expect(b.state.confirm, isNull);
    });
  });

  group('Absent control', () {
    test('unmarked → absent directly; absent → unmarked directly (no questions)', () async {
      final b = await make(richJson());
      b.add(const AttAbsentTapped('e2', today, ''));
      await settle();
      expect(repo.state.leaves.where((l) => l.employeeId == 'e2' && l.date == today).length, 1);
      expect(repo.state.leaves.first.id, 'lv_${today}_e2');
      expect(b.state.confirm, isNull);
      expect(b.state.day.nAbsent, 1);
      expect(b.state.day.nUnmarked, 1);
      b.add(const AttAbsentTapped('e2', today, ''));
      await settle();
      expect(repo.state.leaves, isEmpty);
      expect(b.state.day.nAbsent, 0);
    });

    test('present → absent asks "Mark absent?", then the record is replaced by a leave', () async {
      final b = await make(richJson());
      b.add(const AttPresentTapped('e1', today, ''));
      await settle();
      b.add(const AttAbsentTapped('e1', today, ''));
      await settle();
      expect(b.state.confirm?.kind, ConfirmKind.absent);
      expect(recOf(repo, today, 'e1'), isNotNull);
      b.add(const AttConfirmAccepted());
      await settle();
      expect(recOf(repo, today, 'e1'), isNull);
      expect(repo.state.hasLeave('e1', today), isTrue);
      expect(b.state.expanded, isEmpty);
    });

    test('the Absent confirmation can be cancelled', () async {
      final b = await make(richJson());
      b.add(const AttPresentTapped('e1', today, ''));
      b.add(const AttAbsentTapped('e1', today, ''));
      b.add(const AttConfirmDismissed());
      await settle();
      expect(recOf(repo, today, 'e1'), isNotNull);
      expect(repo.state.leaves, isEmpty);
    });
  });

  group('locked records and inactive staff', () {
    test('a paid record cannot be toggled, marked absent, re-sited or edited', () async {
      final j = richJson();
      (j['attendance'] as List).add(rec(today, 'e1', site: 's1', payoutId: 'p9', otAmount: 10));
      (j['payouts'] as List).add(payoutJson('p9', 'e1', ['${today}_e1']));
      final b = await make(j);
      expect((recOf(repo, today, 'e1') as AttendanceRecord).isPaid, isTrue);
      b.add(const AttPresentTapped('e1', today, ''));
      b.add(const AttAbsentTapped('e1', today, ''));
      b.add(const AttCardSiteChanged('e1', today, '', 's2'));
      b.add(const AttOtCommitted('${today}_e1', '99'));
      b.add(const AttAllowanceToggled('${today}_e1', 'a1'));
      await settle();
      final r = recOf(repo, today, 'e1') as AttendanceRecord;
      expect(r.siteId, 's1');
      expect(r.otAmount, 10);
      expect(r.allowanceIds, isEmpty);
      expect(b.state.confirm, isNull);
      expect(repo.state.leaves, isEmpty);
    });

    test('an inactive employee is not toggleable and has no absent control effect', () async {
      final j = richJson();
      (j['attendance'] as List).add(rec(today, 'e3'));
      final b = await make(j);
      expect(b.state.day.allEmps.map((e) => e.id), contains('e3')); // shown because it has a mark
      b.add(const AttPresentTapped('e3', today, ''));
      b.add(const AttAbsentTapped('e3', today, ''));
      await settle();
      expect(recOf(repo, today, 'e3'), isNotNull);
      expect(b.state.confirm, isNull);
      expect(repo.state.leaves, isEmpty);
      b.add(const AttPresentTapped('e3', '2026-12-19', ''));
      await settle();
      expect(recOf(repo, '2026-12-19', 'e3'), isNull);
    });
  });

  group('auto-expand of the details panel', () {
    test('records present on first render stay collapsed; turning Present expands; leaving collapses; chevron toggles', () async {
      final j = richJson();
      (j['attendance'] as List).add(rec(today, 'e2'));
      final b = await make(j);
      expect(b.state.expanded, isEmpty);
      b.add(const AttPresentTapped('e1', today, ''));
      await settle();
      expect(b.state.expanded, {'${today}_e1'});
      b.add(const AttExpandToggled('${today}_e1'));
      await settle();
      expect(b.state.expanded, isEmpty);
      b.add(const AttExpandToggled('${today}_e2'));
      await settle();
      expect(b.state.expanded, {'${today}_e2'});
      b.add(const AttAbsentTapped('e2', today, ''));
      b.add(const AttConfirmAccepted());
      await settle();
      expect(b.state.expanded, isEmpty);
    });

    test('a change made elsewhere (repository) expands a new record too', () async {
      final b = await make(richJson());
      repo.toggleAttendance(empId: 'e2', date: today);
      await settle();
      expect(b.state.expanded, {'${today}_e2'});
    });
  });

  group('details: allowances, extras, OT', () {
    Future<AttendanceBloc> ticked() async {
      final b = await make(richJson());
      b.add(const AttPresentTapped('e1', today, ''));
      await settle();
      return b;
    }

    const id = '${today}_e1';

    test('preset allowance chips toggle per day; amount defaults to the preset', () async {
      final b = await ticked();
      b.add(const AttAllowanceToggled(id, 'a1'));
      await settle();
      var r = recOf(repo, today, 'e1') as AttendanceRecord;
      expect(r.allowanceIds, ['a1']);
      expect(b.state.calc(r).total, 900);
      b.add(const AttAllowanceToggled(id, 'a1'));
      await settle();
      r = recOf(repo, today, 'e1') as AttendanceRecord;
      expect(r.allowanceIds, isEmpty);
      expect(b.state.calc(r).total, 800);
    });

    test('per-day override; typing the preset removes the override; turning the chip off drops it', () async {
      final b = await ticked();
      b.add(const AttAllowanceToggled(id, 'a1'));
      b.add(const AttAllowanceAmountCommitted(id, 'a1', '150'));
      await settle();
      var r = recOf(repo, today, 'e1') as AttendanceRecord;
      expect(r.allowanceAmounts, {'a1': 150});
      expect(b.state.calc(r).total, 950);
      b.add(const AttAllowanceAmountCommitted(id, 'a1', '100'));
      await settle();
      r = recOf(repo, today, 'e1') as AttendanceRecord;
      expect(r.allowanceAmounts, isEmpty);
      b.add(const AttAllowanceAmountCommitted(id, 'a1', '175'));
      b.add(const AttAllowanceToggled(id, 'a1'));
      await settle();
      r = recOf(repo, today, 'e1') as AttendanceRecord;
      expect(r.allowanceAmounts, isEmpty);
      expect(r.allowanceIds, isEmpty);
    });

    test('invalid / negative / huge allowance text is clamped like the web OT box', () async {
      final b = await ticked();
      b.add(const AttAllowanceToggled(id, 'a1'));
      b.add(const AttAllowanceAmountCommitted(id, 'a1', 'abc'));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).allowanceAmounts, {'a1': 0});
      b.add(const AttAllowanceAmountCommitted(id, 'a1', '20000000'));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).allowanceAmounts, {'a1': 10000000});
    });

    test('extra allowance form: opens with Food, label can change, add validates, max 5, edit, remove', () async {
      final b = await ticked();
      b.add(const AttExtraFormOpened(id));
      await settle();
      expect(b.state.addingExtra, {id: 'Food'});
      b.add(const AttExtraLabelChanged(id, 'Vehicle'));
      b.add(const AttExtraSubmitted(id, ''));
      await settle();
      expect(b.state.addingExtra, {id: 'Vehicle'}); // invalid: form stays
      b.add(const AttExtraSubmitted(id, '0'));
      await settle();
      expect(b.state.addingExtra, {id: 'Vehicle'});
      b.add(const AttExtraSubmitted(id, '75'));
      await settle();
      expect(b.state.addingExtra, isEmpty);
      var r = recOf(repo, today, 'e1') as AttendanceRecord;
      expect(r.extraAllowances.map((x) => (x.label, x.amount)), [('Vehicle', 75.0)]);
      b.add(const AttExtraAmountCommitted(id, 0, '80'));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).extraAllowances.first.amount, 80);
      for (var i = 0; i < 6; i++) {
        b.add(const AttExtraFormOpened(id));
        b.add(AttExtraSubmitted(id, '${10 + i}'));
      }
      await settle();
      r = recOf(repo, today, 'e1') as AttendanceRecord;
      expect(r.extraAllowances.length, 5);
      b.add(const AttExtraRemoved(id, 0));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).extraAllowances.length, 4);
      b.add(const AttExtraFormClosed(id));
      await settle();
      expect(b.state.addingExtra, isEmpty);
    });

    test('the form is closed when the card stops being Present', () async {
      final b = await ticked();
      b.add(const AttExtraFormOpened(id));
      await settle();
      b.add(const AttAbsentTapped('e1', today, ''));
      b.add(const AttConfirmAccepted());
      await settle();
      expect(b.state.addingExtra, isEmpty);
    });

    test('ONE OT row: new records default to amount mode, legacy records to hours', () async {
      final j = richJson();
      (j['attendance'] as List).add({...rec('2026-12-19', 'e1'), 'otMode': null}..remove('otMode'));
      final b = await make(j);
      b.add(const AttPresentTapped('e1', today, ''));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).otMode, 'amount');
      expect((recOf(repo, '2026-12-19', 'e1') as AttendanceRecord).otMode, 'hours'); // legacy: no otMode stored
    });

    test('OT amount: commit clamps and stores; unchanged value does nothing', () async {
      final b = await ticked();
      b.add(const AttOtCommitted(id, '200'));
      await settle();
      final r = recOf(repo, today, 'e1') as AttendanceRecord;
      expect(r.otAmount, 200);
      expect(b.state.calc(r).ot, 200);
      b.add(const AttOtCommitted(id, '-5'));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).otAmount, 0);
      b.add(const AttOtCommitted(id, '2.456'));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).otAmount, 2.46);
    });

    test('OT hours: 2 h of ₹800 wage = ₹200, capped at 24 h, uses the employee OT rate when set', () async {
      final b = await ticked();
      b.add(const AttOtModeChanged(id, 'hours'));
      b.add(const AttOtCommitted(id, '2'));
      await settle();
      var r = recOf(repo, today, 'e1') as AttendanceRecord;
      expect(r.otMode, 'hours');
      expect(b.state.calc(r).ot, 200);
      expect(b.state.calc(r).total, 1000);
      b.add(const AttOtCommitted(id, '30'));
      await settle();
      r = recOf(repo, today, 'e1') as AttendanceRecord;
      expect(r.otHours, 24);
      b.add(const AttOtModeChanged(id, 'amount'));
      await settle();
      expect((recOf(repo, today, 'e1') as AttendanceRecord).otMode, 'amount');
    });

    test('hand-checked day: wage 800 + food override 150 + OT amount 200 + extra vehicle 75 = 1,225', () async {
      final b = await ticked();
      b.add(const AttAllowanceToggled(id, 'a1'));
      b.add(const AttAllowanceAmountCommitted(id, 'a1', '150'));
      b.add(const AttOtCommitted(id, '200'));
      b.add(const AttExtraFormOpened(id));
      b.add(const AttExtraLabelChanged(id, 'Vehicle'));
      b.add(const AttExtraSubmitted(id, '75'));
      await settle();
      final r = recOf(repo, today, 'e1') as AttendanceRecord;
      final a = calcRec(r, b.state.emp('e1'));
      expect(a.wage, 800);
      expect(a.allowTotal, 225);
      expect(a.ot, 200);
      expect(a.total, 1225);
      expect(b.state.day.dayTotal, 1225);
    });
  });

  group('filters', () {
    Future<AttendanceBloc> mixed() async {
      final j = richJson();
      (j['attendance'] as List).add(rec(today, 'e1', site: 's1'));
      (j['leaves'] ??= <dynamic>[]);
      (j['leaves'] as List).add({'id': 'lv_${today}_e2', 'employeeId': 'e2', 'date': today, 'createdAt': today});
      return make(j);
    }

    test('Show: All / Present / Absent / Unmarked and the "{n} of {total}" counts', () async {
      final b = await mixed();
      expect(b.state.day.emps.length, 2);
      b.add(const AttShowChanged('present'));
      await settle();
      expect(b.state.day.emps.map((e) => e.id), ['e1']);
      expect(b.state.day.allEmps.length, 2);
      b.add(const AttShowChanged('absent'));
      await settle();
      expect(b.state.day.emps.map((e) => e.id), ['e2']);
      b.add(const AttShowChanged('unmarked'));
      await settle();
      expect(b.state.day.emps, isEmpty);
      expect(b.state.filtersActive, isTrue);
    });

    test('search and site filter combine; site "none"; Clear all resets', () async {
      final b = await mixed();
      b.add(const AttSiteFilterChanged(['s1']));
      await settle();
      expect(b.state.day.emps.map((e) => e.id), ['e1']);
      b.add(const AttSiteFilterChanged(['s2']));
      await settle();
      expect(b.state.day.emps, isEmpty);
      b.add(const AttSiteFilterChanged(['s1']));
      b.add(const AttQueryChanged('bij'));
      await settle();
      expect(b.state.day.emps, isEmpty);
      b.add(const AttQueryChanged('ra'));
      await settle();
      expect(b.state.day.emps.map((e) => e.id), ['e1']);
      b.add(const AttFiltersCleared());
      await settle();
      expect(b.state.filters.siteIds, isEmpty);
      expect(b.state.filters.q, '');
      expect(b.state.filters.show, 'all');
      expect(b.state.filtersActive, isFalse);
      expect(b.state.day.emps.length, 2);
    });

    test('filters survive a date change; the site filter ignores unmarked staff', () async {
      final b = await mixed();
      b.add(const AttSiteFilterChanged(['none']));
      b.add(const AttDateChanged('2026-12-16'));
      await settle();
      expect(b.state.filters.siteIds, ['none']);
      expect(b.state.day.emps, isEmpty); // both worked at sites that day
    });
  });

  group('date and view', () {
    test('step ±1, set, invalid ignored, expanded cleared, seeds', () async {
      final j = richJson();
      (j['attendance'] as List).add(rec(today, 'e1'));
      final b = await make(j);
      b.add(const AttExpandToggled('${today}_e1'));
      b.add(const AttDateStepped(-1));
      await settle();
      expect(b.state.date, '2026-12-19');
      expect(b.state.expanded, isEmpty);
      b.add(const AttDateStepped(2));
      await settle();
      expect(b.state.date, '2026-12-21');
      b.add(const AttDateChanged(''));
      b.add(const AttDateChanged('nope'));
      await settle();
      expect(b.state.date, '2026-12-21');
      b.add(const AttDateChanged('2027-01-01'));
      await settle();
      expect(b.state.date, '2027-01-01');
      b.add(const AttDateStepped(-1));
      await settle();
      expect(b.state.date, '2026-12-31');
      b.add(const AttViewChanged('cal'));
      await settle();
      expect(b.state.view, AttView.calendar);
      b.add(const AttSeeded(date: '2026-12-14', siteId: 's2'));
      await settle();
      expect((b.state.view, b.state.date, b.state.topSite), (AttView.day, '2026-12-14', 's2'));
      expect(b.state.day.recs.length, 1);
    });

    test('Day view numbers follow the date: ST 16 Dec = Raju 800 + Biju 700 + 2 h OT (₹175)', () async {
      final b = await make(stJson(), date: '2026-12-16');
      expect(b.state.day.recs.length, 2);
      expect(b.state.day.dayTotal, 800 + 700 + 175); // Biju 700 + 2 h x (700 / 8) OT, Raju 800
    });
  });

  group('calendar', () {
    test('month stepping across the year, Today, filters, inactive-staff toggle', () async {
      final b = await make(richJson());
      expect((b.state.calYear, b.state.calMonth), (2026, 12));
      b.add(const AttCalStepped(1));
      await settle();
      expect((b.state.calYear, b.state.calMonth), (2027, 1));
      b.add(const AttCalStepped(-2));
      await settle();
      expect((b.state.calYear, b.state.calMonth), (2026, 11));
      b.add(const AttCalToday());
      await settle();
      expect((b.state.calYear, b.state.calMonth), (2026, 12));
      expect(b.state.calendar.n, 5);
      b.add(const AttCalSitesChanged(['s1']));
      await settle();
      expect(b.state.calendar.n, 2);
      b.add(const AttCalStaffChanged(['e1']));
      await settle();
      expect(b.state.calendar.n, 1); // 14 Dec, Raju at Villa Kochi
      b.add(const AttCalInactiveToggled());
      await settle();
      expect(b.state.calInactive, isTrue);
      b.add(const AttCalFiltersCleared());
      await settle();
      expect(b.state.calendar.n, 5);
      expect(b.dayDetailFor('2026-12-16').nWork, 2);
    });
  });

  test('an outside change (another screen, restore) is reflected', () async {
    final b = await make(richJson());
    repo.markLeave(empId: 'e1', date: today);
    await settle();
    expect(b.state.day.nAbsent, 1);
    expect(b.state.leaveFor('e1', today), isTrue);
  });
}
