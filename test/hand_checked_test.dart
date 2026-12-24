// The numbers worked out by hand from the web app / spec.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/storage/key_value_store.dart';
import 'package:sitepay/data/models/app_state.dart';
import 'package:sitepay/data/models/attendance.dart';
import 'package:sitepay/data/models/employee.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/calc.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/domain/figures.dart';
import 'package:sitepay/domain/home.dart';
import 'package:sitepay/domain/inputs.dart';
import 'package:sitepay/domain/wages.dart';

import 'support/golden_support.dart';

AppState _st() => AppState.fromJson(jsonDecode(File('test/fixtures/st_state.json').readAsStringSync()) as Map<String, dynamic>);

Future<SitePayRepository> _repo([AppState? s]) async {
  final store = MemoryKeyValueStore();
  if (s != null) await store.setString('sitepay_v1', jsonEncode(s.toJson()));
  return SitePayRepository.open(store, debounce: Duration.zero);
}

void main() {
  setUp(() {
    freezeWorld();
    useFixedIds();
  });

  group('ST seed (hand-checked)', () {
    test('Home this month: spent 32,875 (3,875 + 29,000), received 59,000, wages due 3,875, owe 16,000', () {
      final h = homeSummary(_st());
      expect(h.cur.spent, 32875);
      expect(h.cur.received, 59000);
      expect(h.cur.wages, 3875);
      expect(h.cur.owe, 16000);
      expect(h.cur.profit, 26125);
      expect(h.cur.collect, 14000);
      final books = Books(_st());
      final o = overallFigures(_st(), books.calc, const Filters(period: 'month'), periodRange(const Filters(period: 'month')), books.siteSet);
      expect(o.labour, 3875);
      expect(o.spent - o.labour, 29000);
    });

    test('Villa Kochi: received 25,000, labour 1,675, expenses 12,000, profit 11,325, contract balance 75,000', () {
      final s = _st();
      final books = Books(s);
      const f = Filters();
      final sf = siteFigures(s, books.calc, s.siteById('s1')!, f, periodRange(f), books.siteSet);
      expect(sf.received, 25000);
      expect(sf.staff, 1675);
      expect(sf.exp, 12000);
      expect(sf.profit, 11325);
      expect(sf.balance, 75000);
    });
  });

  group('wage maths', () {
    test('Raju: 800 wage + food 150 (preset 100, day override) + OT amount 200 + extra vehicle 75 = 1,225', () {
      const raju = Employee(
        id: 'r',
        name: 'Raju',
        dailyWage: 800,
        allowances: [Allowance(id: 'food', label: 'Food', amount: 100)],
      );
      const rec = AttendanceRecord(
        id: '2026-12-20_r',
        date: '2026-12-20',
        employeeId: 'r',
        otMode: 'amount',
        otAmount: 200,
        allowanceIds: ['food'],
        allowanceAmounts: {'food': 150},
        extraAllowances: [ExtraAllowance(label: 'Vehicle', amount: 75)],
      );
      final c = calcRec(rec, raju);
      expect(c.wage, 800);
      expect(c.allowTotal, 225);
      expect(c.ot, 200);
      expect(c.total, 1225);
    });

    test('OT hours use wage/8 unless the employee has an own rate', () {
      const e1 = Employee(id: 'a', name: 'A', dailyWage: 800);
      const e2 = Employee(id: 'b', name: 'B', dailyWage: 800, otRate: 150);
      const r = AttendanceRecord(id: 'x', date: '2026-12-20', employeeId: 'a', otHours: 2.5);
      expect(calcRec(r, e1).ot, 250);
      expect(calcRec(r, e2).ot, 375);
    });

    Future<(SitePayRepository, String)> oneDay(double wage) async {
      final repo = await _repo();
      final e = repo.addEmployee(EmployeeInput(name: 'W$wage', wage: '$wage')).value!;
      repo.toggleAttendance(empId: e.id, date: '2026-12-19');
      return (repo, e.id);
    }

    test('partial payout 600 on 1,100 leaves 500 owed (carry)', () async {
      final (repo, id) = await oneDay(1100);
      final g = allUnpaidGroup(repo.state, repo.state.employeeById(id)!);
      expect(g.total, 1100);
      expect(repo.markPaid(g, 600).isOk, isTrue);
      expect(balanceMap(repo.state)[id], 500);
      expect(wagesDue(repo.state)[id], 500);
      await repo.dispose();
    });

    test('extra payout 1,500 on 1,100 becomes an advance of 400 (balance -400)', () async {
      final (repo, id) = await oneDay(1100);
      final g = allUnpaidGroup(repo.state, repo.state.employeeById(id)!);
      expect(repo.markPaid(g, 1500).isOk, isTrue);
      expect(balanceMap(repo.state)[id], -400);
      expect(wagesDue(repo.state)[id] ?? 0, 0);
      await repo.dispose();
    });

    test('undo restores unpaid days and clears the balance', () async {
      final (repo, id) = await oneDay(1100);
      final g = allUnpaidGroup(repo.state, repo.state.employeeById(id)!);
      repo.markPaid(g, 600);
      final pid = repo.state.payouts.single.id;
      repo.undoPayout(pid);
      expect(repo.state.payouts, isEmpty);
      expect(repo.state.attendance.single.isPaid, isFalse);
      expect(balanceMap(repo.state)[id] ?? 0, 0);
      await repo.dispose();
    });
  });

  group('estimates', () {
    EstimateDraft draft({String lump = ''}) => EstimateDraft(
          date: '2026-12-20',
          mats: const [
            EstMaterialDraft(name: 'Cement', qty: '3', unit: 'bag', rate: '400'),
            EstMaterialDraft(name: 'Sand', qty: '2', unit: 'nos', rate: ''),
          ],
          cons: const [EstContractDraft(name: 'Labour', amount: '5000')],
          lump: lump,
        );

    test('3 bag x 400 + Sand (no rate) + Labour 5,000 = 6,200', () {
      final t = draftTotals(draft(), isContract: true);
      expect(t.mat, 1200);
      expect(t.matUn, 1);
      expect(t.grand, 6200);
    });

    test('fixed contract price 8,000 replaces the 5,000 labour rows: 1,200 + 8,000 = 9,200', () {
      final t = draftTotals(draft(lump: '8000'), isContract: true);
      expect(t.hasLump, isTrue);
      expect(t.contract, 8000);
      expect(t.grand, 9200);
    });

    test('numbering starts at EST-0001 and counts on', () async {
      final repo = await _repo(_st());
      expect(repo.nextEstimateNo(), 'EST-0001');
      final r = repo.saveEstimate(draft(), siteId: 's1');
      expect(r.isOk, isTrue, reason: r.error);
      expect(r.value!.no, 'EST-0001');
      expect(repo.nextEstimateNo(), 'EST-0002');
      await repo.dispose();
    });
  });
}
