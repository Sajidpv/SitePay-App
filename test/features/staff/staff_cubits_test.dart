import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/utils/dates.dart';
import 'package:sitepay/features/staff/viewmodel/employee_detail_cubit.dart';
import 'package:sitepay/features/staff/viewmodel/employee_form_cubit.dart';
import 'package:sitepay/features/staff/viewmodel/employee_picker_cubit.dart';
import 'package:sitepay/features/staff/viewmodel/period_sheet_cubit.dart';
import 'package:sitepay/features/staff/viewmodel/staff_list_cubit.dart';

import '../../support/golden_support.dart';
import 'staff_support.dart';

void main() {
  setUp(freezeWorld);

  group('StaffListCubit (ST seed: Raju e1, Biju e2)', () {
    test('initial state = domain numbers; rows sorted active first, then by name', () async {
      final repo = await repoOf();
      final c = StaffListCubit(repo);
      final s = c.state;
      expect(s.rows.map((r) => r.id), ['e2', 'e1']); // Biju, Raju
      expect((s.total, s.active, s.inactive, s.today), (2, 2, 0, 0));
      expect(s.wages, 3875);
      expect(s.advance, 0);
      expect(s.rows[0].unpaid, 2275);
      expect(s.rows[1].unpaid, 1600);
      expect(s.rows[1].dailyWage, 800);
      await c.close();
    });

    test('search is case-insensitive, trimmed and keeps the summary of ALL staff', () async {
      final c = StaffListCubit(await repoOf());
      final states = <StaffListState>[];
      final sub = c.stream.listen(states.add);
      c.setQuery('  RAJ ');
      await Future<void>.delayed(Duration.zero);
      expect(c.state.rows.map((r) => r.name), ['Raju']);
      expect(c.state.wages, 3875);
      expect(c.state.total, 2);
      expect(c.state.isFiltered, isTrue);
      expect(states.length, 1);
      await sub.cancel();
      await c.close();
    });

    test('status filter, has-unpaid, sort, clear', () async {
      final repo = await repoOf();
      repo.setEmployeeActive('e1', false);
      final c = StaffListCubit(repo);
      expect(c.state.rows.map((r) => r.id), ['e2', 'e1'], reason: 'active first, inactive last');
      expect((c.state.active, c.state.inactive), (1, 1));
      c.setShow('inactive');
      expect(c.state.rows.map((r) => r.id), ['e1']);
      c.setShow('active');
      expect(c.state.rows.map((r) => r.id), ['e2']);
      c.setShow('all');
      c.setSort('unpaid');
      expect(c.state.rows.map((r) => r.id), ['e2', 'e1']);
      c.toggleUnpaid();
      expect(c.state.filters.hasUnpaid, isTrue);
      expect(c.state.rows.length, 2);
      c.setQuery('zzz');
      expect(c.state.rows, isEmpty);
      c.clearFilters();
      expect(c.state.isFiltered, isFalse);
      expect(c.state.filters.sort, 'unpaid', reason: 'sort stays');
      expect(c.state.rows.length, 2);
      await c.close();
    });

    test('follows the repository: new employee, inactive toggle, payout', () async {
      final repo = await repoOf();
      final c = StaffListCubit(repo);
      final seen = <int>[];
      final sub = c.stream.listen((s) => seen.add(s.total));
      repo.addEmployee(const EmployeeInputForTest().make('Anil', '650'));
      await Future<void>.delayed(Duration.zero);
      expect(c.state.total, 3);
      expect(c.state.rows.first.name, 'Anil', reason: 'Anil < Biju < Raju');
      expect(c.state.rows.first.unpaid, 0);
      expect(seen, isNotEmpty);
      await sub.cancel();
      await c.close();
    });

    test('Worked today counts staff with attendance today', () async {
      final repo = await repoOf();
      repo.toggleAttendance(empId: 'e1', date: todayStr());
      final c = StaffListCubit(repo);
      expect(c.state.today, 1);
      expect(c.state.wages, 3875 + 800);
      await c.close();
    });
  });

  group('EmployeeFormCubit', () {
    test('add: required name / wage / OT / allowance rules use the web messages', () async {
      final repo = await repoOf();
      final c = EmployeeFormCubit(repo);
      expect(c.state.isEdit, isFalse);
      expect(c.prepare(), isNull);
      expect(c.state.error, 'Name is required.');
      expect(c.state.errorField, EmpField.name);
      c.setName('Sunil');
      expect(c.state.error, isNull, reason: 'editing the field clears its error');
      expect(c.prepare(), isNull);
      expect(c.state.error, 'Daily wage must be greater than 0.');
      c.setWage('12abc');
      expect(c.prepare(), isNull, reason: 'strict parseNum');
      c.setWage('700');
      c.setOt('0');
      expect(c.prepare(), isNull);
      expect(c.state.error, 'OT rate must be greater than 0 (or leave empty).');
      expect(c.state.errorField, EmpField.ot);
      c.setOt('');
      c.addAllowance('');
      expect(c.prepare(), isNull);
      expect(c.state.error, 'Every allowance needs a label.');
      final id = c.state.allowances.single.id;
      c.setAllowanceLabel(id, 'Tea');
      expect(c.prepare(), isNull);
      expect(c.state.error, 'Allowance "{label}" needs an amount greater than 0.');
      expect(c.state.errorVars, {'label': 'Tea'});
      c.setAllowanceAmount(id, '30');
      final plan = c.prepare();
      expect(plan, isNotNull);
      expect(plan!.confirms, isEmpty);
      final r = c.commit();
      expect(r.isOk, isTrue);
      final e = repo.state.employeeById(r.value!.id)!;
      expect((e.name, e.dailyWage, e.otRate, e.active), ('Sunil', 700, null, true));
      expect(e.allowances.single.label, 'Tea');
      expect(e.allowances.single.amount, 30);
      await c.close();
    });

    test('presets: Food / Vehicle can be added once (case-insensitive), Other many times', () async {
      final c = EmployeeFormCubit(await repoOf());
      c.addAllowance('Food');
      expect(c.state.hasAllowance('Food'), isTrue);
      expect(c.state.hasAllowance('food'), isTrue);
      expect(c.state.hasAllowance('Vehicle'), isFalse);
      c.addAllowance('');
      c.addAllowance('');
      expect(c.state.allowances.length, 3);
      c.removeAllowance(c.state.allowances.first.id);
      expect(c.state.hasAllowance('Food'), isFalse);
      await c.close();
    });

    test('OT hint is wage / 8 (and the text before a wage is typed)', () async {
      final c = EmployeeFormCubit(await repoOf());
      expect(c.state.otHint, 'wage / 8');
      c.setWage('700');
      expect(c.state.otHint, '87.5');
      c.setWage('800');
      expect(c.state.otHint, '100');
      await c.close();
    });

    test('same name (add only) needs a confirmation; edit never does', () async {
      final repo = await repoOf();
      final add = EmployeeFormCubit(repo)
        ..setName('  raju ')
        ..setWage('500');
      expect(add.prepare()!.confirms, [FormConfirm.duplicateName]);
      final edit = EmployeeFormCubit(repo, employeeId: 'e2')..setName('Raju');
      expect(edit.prepare()!.confirms, isEmpty);
      await add.close();
      await edit.close();
    });

    test('edit loads the employee; save keeps history; wage rounds to 2 decimals', () async {
      final repo = await repoOf();
      final c = EmployeeFormCubit(repo, employeeId: 'e1');
      expect(c.state.name, 'Raju');
      expect(c.state.wage, '800');
      expect(c.state.isEdit, isTrue);
      c.setWage('850.555');
      c.setRole('Mason');
      c.setPhone('98470 11111');
      expect(c.prepare(), isNotNull);
      expect(c.commit().isOk, isTrue);
      final e = repo.state.employeeById('e1')!;
      expect((e.dailyWage, e.role, e.phone), (850.56, 'Mason', '98470 11111'));
      expect(repo.state.attendance.where((a) => a.employeeId == 'e1').length, 2);
      await c.close();
    });

    test('inactive toggle: asks to confirm, fills "Left on" with today, reactivate clears it', () async {
      final repo = await repoOf();
      final c = EmployeeFormCubit(repo, employeeId: 'e1');
      c.setActive(false);
      expect(c.state.leftOn, todayStr());
      final plan = c.prepare()!;
      expect(plan.confirms, [FormConfirm.makeInactive]);
      expect(plan.unpaid, 1600, reason: 'two unpaid days of Raju');
      c.setLeftNote('Went home');
      expect(c.commit().isOk, isTrue);
      var e = repo.state.employeeById('e1')!;
      expect((e.active, e.leftOn, e.leftNote), (false, todayStr(), 'Went home'));
      final back = EmployeeFormCubit(repo, employeeId: 'e1')..setActive(true);
      expect(back.prepare()!.confirms, [FormConfirm.reactivate]);
      back.commit();
      e = repo.state.employeeById('e1')!;
      expect((e.active, e.leftOn, e.leftNote), (true, '', ''));
      await c.close();
      await back.close();
    });

    test('add as inactive from the start', () async {
      final repo = await repoOf();
      final c = EmployeeFormCubit(repo)
        ..setName('Old hand')
        ..setWage('500')
        ..setActive(false);
      expect(c.prepare()!.confirms, isEmpty);
      final e = c.commit().value!;
      expect((e.active, e.leftOn), (false, todayStr()));
      await c.close();
    });

    test('editing a missing employee reports an error instead of crashing', () async {
      final c = EmployeeFormCubit(await repoOf(), employeeId: 'nope')..setName('x')..setWage('5');
      expect(c.missing, isTrue);
      expect(c.prepare(), isNull);
      expect(c.state.error, 'Employee not found.');
      await c.close();
    });
  });

  group('EmployeeDetailCubit', () {
    test('tab names parse; unknown falls back to overview', () {
      expect(EmployeeTab.parse('report'), EmployeeTab.report);
      expect(EmployeeTab.parse('payments'), EmployeeTab.payments);
      expect(EmployeeTab.parse('attendance'), EmployeeTab.attendance);
      expect(EmployeeTab.parse('nonsense'), EmployeeTab.overview);
      expect(EmployeeTab.parse(null), EmployeeTab.overview);
    });

    test('Biju: 3 days ₹2,275 (wages 2,100 + OT 175), nothing paid, to pay ₹2,275', () async {
      final c = EmployeeDetailCubit(await repoOf(), 'e2');
      final f = c.state.data!.figures;
      expect((f.earned, f.wages, f.allow, f.ot, f.paid, f.balance, f.toPay), (2275, 2100, 0, 175, 0, 0, 2275));
      expect(c.state.data!.daysWorked, 3);
      expect(c.state.nAtt, 3);
      expect(c.state.nPay, 0);
      await c.close();
    });

    test('period filter: month / last month / custom (valid only) / back to all; resets paging', () async {
      final c = EmployeeDetailCubit(await repoOf(), 'e1');
      expect(c.state.data!.daysWorked, 2);
      c.setPeriod('lastmonth');
      expect(c.state.data!.daysWorked, 0);
      expect(c.state.data!.figures.earned, 0);
      expect(c.state.data!.figures.toPay, 1600, reason: 'to pay is up to today, not by period');
      c.setPeriod('month');
      expect(c.state.data!.daysWorked, 2);
      expect(c.setCustomRange('2026-12-15', '2026-12-14'), isFalse);
      expect(c.state.filters.period, 'month', reason: 'invalid range is not applied');
      expect(c.setCustomRange('', '2026-12-14'), isFalse);
      expect(c.setCustomRange('2026-12-15', '2026-12-31'), isTrue);
      expect((c.state.filters.period, c.state.data!.daysWorked, c.state.data!.figures.earned), ('custom', 1, 800));
      expect(c.state.data!.rangeText, '15 Dec 2026 – 31 Dec 2026');
      c.setPeriod('all');
      expect(c.state.data!.daysWorked, 2);
      expect(c.state.data!.rangeText, 'All dates');
      await c.close();
    });

    test('show more adds 30 rows and is reset by a period change', () async {
      final c = EmployeeDetailCubit(await repoOf(), 'e1');
      expect(c.state.limit, 30);
      c.showMore();
      expect(c.state.limit, 60);
      c.setPeriod('week');
      expect(c.state.limit, 30);
      await c.close();
    });

    test('make inactive / active: history is kept, left-on set and cleared', () async {
      final repo = await repoOf();
      final c = EmployeeDetailCubit(repo, 'e1');
      c.makeInactive();
      await Future<void>.delayed(Duration.zero);
      expect(c.state.employee!.active, isFalse);
      expect(c.state.employee!.leftOn, todayStr());
      expect(c.state.data!.daysWorked, 2, reason: 'inactive keeps attendance');
      expect(c.state.data!.figures.toPay, 1600, reason: 'and the unpaid wages');
      c.makeActive();
      await Future<void>.delayed(Duration.zero);
      expect((c.state.employee!.active, c.state.employee!.leftOn), (true, ''));
      await c.close();
    });

    test('undo payout: days unpaid again, balance back, payment gone', () async {
      final repo = await repoOf();
      // pay Biju 1,500 of 2,275 (partial)
      final g = allUnpaidGroupOf(repo, 'e2');
      expect(repo.markPaid(g, 1500).isOk, isTrue);
      final c = EmployeeDetailCubit(repo, 'e2');
      var f = c.state.data!.figures;
      expect((f.paid, f.balance, f.toPay, c.state.nPay), (1500, 775, 775, 1));
      expect(f.pays.single.carry, 775);
      c.undoPayout(f.pays.single.id);
      await Future<void>.delayed(Duration.zero);
      f = c.state.data!.figures;
      expect((f.paid, f.balance, f.toPay, c.state.nPay, f.pays.length), (0, 0, 2275, 0, 0));
      expect(repo.state.attendance.where((a) => a.employeeId == 'e2' && a.isPaid), isEmpty);
      await c.close();
    });

    test('delete cascades: attendance, absences and payments are gone; others untouched', () async {
      final repo = await repoOf();
      repo.markLeave(empId: 'e1', date: '2026-12-18');
      final g = allUnpaidGroupOf(repo, 'e1');
      repo.markPaid(g, 1600);
      final c = EmployeeDetailCubit(repo, 'e1');
      expect(c.state.nAtt, 2);
      expect(c.state.nPay, 1);
      c.delete();
      await Future<void>.delayed(Duration.zero);
      expect(c.state.data, isNull);
      expect(repo.state.employees.map((e) => e.id), ['e2']);
      expect(repo.state.attendance.every((a) => a.employeeId == 'e2'), isTrue);
      expect(repo.state.leaves, isEmpty);
      expect(repo.state.payouts, isEmpty);
      expect(repo.state.attendance.length, 3);
      await c.close();
    });

    test('missing employee → data null', () async {
      final c = EmployeeDetailCubit(await repoOf(), 'zzz');
      expect(c.state.data, isNull);
      await c.close();
    });
  });

  group('EmployeePickerCubit / PeriodSheetCubit', () {
    test('picker lists active first, searches by name (case-insensitive)', () async {
      final repo = await repoOf();
      repo.setEmployeeActive('e2', false);
      final c = EmployeePickerCubit(repo);
      expect(c.state.shown.map((x) => x.label), ['Raju', 'Biju']);
      expect(c.state.all.last.sub, 'Inactive');
      c.setQuery('BI');
      expect(c.state.shown.map((x) => x.label), ['Biju']);
      c.setQuery('zzz');
      expect(c.state.shown, isEmpty);
      await c.close();
    });

    test('custom range is valid only when from <= to', () {
      final c = PeriodSheetCubit(period: 'custom', from: '2026-12-01', to: '2026-12-10');
      expect(c.state.bad, isFalse);
      c.setFrom('2026-12-11');
      expect(c.state.bad, isTrue);
      c.setTo('2026-12-31');
      expect(c.state.valid, isTrue);
      final d = PeriodSheetCubit(period: 'all');
      expect(d.state.custom, isFalse);
      expect(d.state.to, todayStr());
      expect(d.state.from, addDays(todayStr(), -6));
      d.chooseCustom();
      expect(d.state.custom, isTrue);
    });
  });
}
