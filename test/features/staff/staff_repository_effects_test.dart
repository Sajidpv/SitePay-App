// What the staff actions do to the books (repository use-cases) – the rules of the web app.
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/data/models/app_state.dart';
import 'package:sitepay/domain/calc.dart';
import 'package:sitepay/domain/figures.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/domain/home.dart';
import 'package:sitepay/domain/wages.dart';

import '../../support/golden_support.dart';
import 'staff_support.dart';

void main() {
  setUp(freezeWorld);

  test('inactive employee keeps all history and stays payable; cannot be ticked on new days', () async {
    final repo = await repoOf();
    final before = wagesDue(repo.state);
    repo.setEmployeeActive('e1', false);
    expect(repo.state.attendance.where((a) => a.employeeId == 'e1').length, 2);
    expect(wagesDue(repo.state)['e1'], before['e1'], reason: 'unpaid days still due in Pay');
    expect(toPayView(repo.state, Filters.forKey('pay').copyWith(period: 'all')).groups.any((g) => g.emp.id == 'e1'), isTrue);
    repo.toggleAttendance(empId: 'e1', date: '2026-12-19');
    expect(repo.state.attendance.where((a) => a.employeeId == 'e1' && a.date == '2026-12-19'), isEmpty, reason: 'locked');
    // can still be paid
    expect(repo.markPaid(allUnpaidGroupOf(repo, 'e1'), 1600).isOk, isTrue);
    expect(wagesDue(repo.state)['e1'], 0);
    // and reactivated: left-on / note cleared
    repo.setEmployeeActive('e1', true);
    expect(repo.state.employeeById('e1')!.leftOn, '');
  });

  test('Home "wages to pay" == Staff tab "Wages to pay" == Pay (same helper)', () async {
    final repo = await repoOf();
    repo.markPaid(allUnpaidGroupOf(repo, 'e2'), 1000);
    final s = repo.state;
    final staff = staffTotals(s);
    expect(staff.$1, wagesDue(s).values.fold<double>(0, (a, b) => a + b));
    expect(homeSummary(s, range: 'all').all.wages, staff.$1);
  });

  test('delete = the web cascade: employee + attendance + absences + payments, nothing else', () async {
    final repo = await repoOf();
    repo.markLeave(empId: 'e1', date: '2026-12-18');
    repo.markPaid(allUnpaidGroupOf(repo, 'e1'), 1200);
    repo.markLeave(empId: 'e2', date: '2026-12-18');
    final s0 = repo.state;
    repo.deleteEmployee('e1');
    final s1 = repo.state;
    // expected: the web's filter of the four collections
    expect(s1.employees, s0.employees.where((e) => e.id != 'e1').toList());
    expect(s1.attendance, s0.attendance.where((a) => a.employeeId != 'e1').toList());
    expect(s1.leaves, s0.leaves.where((l) => l.employeeId != 'e1').toList());
    expect(s1.payouts, s0.payouts.where((p) => p.employeeId != 'e1').toList());
    expect(s1.sites, s0.sites);
    expect(s1.expenses, s0.expenses);
    expect(s1.siteReceipts, s0.siteReceipts);
    expect(s1.supplierPayments, s0.supplierPayments);
    // Biju's numbers are untouched
    expect(wagesDue(s1)['e2'], wagesDue(s0)['e2']);
    expect(balanceMap(s1)['e2'] ?? 0, balanceMap(s0)['e2'] ?? 0);
    expect(balanceMap(s1).containsKey('e1'), isFalse);
  });

  for (final name in goldenNames()) {
    test('delete cascade on dataset $name: others unchanged, site costs drop by the deleted labour', () async {
      final s0 = goldenState(loadGolden(name));
      if (s0.employees.isEmpty) return;
      final victim = s0.employees.first.id;
      final repo = await repoOf(s0);
      final due0 = wagesDue(s0);
      final bal0 = balanceMap(s0);
      repo.deleteEmployee(victim);
      final s1 = repo.state;
      expect(s1.employees.length, s0.employees.length - 1);
      for (final e in s1.employees) {
        near(wagesDue(s1)[e.id] ?? 0, due0[e.id] ?? 0, '$name ${e.id} due');
        near(balanceMap(s1)[e.id] ?? 0, bal0[e.id] ?? 0, '$name ${e.id} balance');
      }
      expect(s1.attendance.any((a) => a.employeeId == victim), isFalse);
      expect(s1.payouts.any((p) => p.employeeId == victim), isFalse);
      expect(s1.leaves.any((l) => l.employeeId == victim), isFalse);
      final f = Filters.forKey('rpt');
      final b0 = Books(s0), b1 = Books(s1);
      final all0 = overallFigures(s0, b0.calc, f, periodRange(f), b0.siteSet);
      final all1 = overallFigures(s1, b1.calc, f, periodRange(f), b1.siteSet);
      expect(all1.labour, lessThanOrEqualTo(all0.labour));
    });
  }

  test('same-name employees are allowed by the repository (the form asks first)', () async {
    final repo = await repoOf();
    expect(repo.employeeNameExists(' RAJU '), isTrue);
    expect(repo.employeeNameExists('Raju', exceptId: 'e1'), isFalse);
    expect(repo.addEmployee(const EmployeeInputForTest().make('Raju', '900')).isOk, isTrue);
    expect(repo.state.employees.where((e) => e.name == 'Raju').length, 2);
  });
}

/// (wages to pay, advance) as the Staff tab shows them.
(double, double) staffTotals(AppState s) {
  var wages = 0.0, adv = 0.0;
  final due = wagesDue(s);
  final bal = balanceMap(s);
  for (final e in s.employees) {
    wages += due[e.id] ?? 0;
    if ((bal[e.id] ?? 0) < 0) adv += -bal[e.id]!;
  }
  return (wages, adv);
}
