// The staff screens' numbers must equal what the real web app computed (test/golden/*.json,
// produced by tool/golden/extract_web.py) and the web's Report-tab texts/tiles
// (fixtures/web_report_texts.json, produced by tool/web_report_texts.py).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/l10n/l10n_registry.dart';
import 'package:sitepay/data/models/app_state.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/features/staff/viewmodel/employee_detail_cubit.dart';
import 'package:sitepay/features/staff/viewmodel/employee_report.dart';
import 'package:sitepay/features/staff/viewmodel/staff_list_cubit.dart';

import '../../support/golden_support.dart';
import 'staff_support.dart';

List<String> _ids(Iterable<Object?> l) => l.map((e) => e! as String).toList();

void main() {
  setUpAll(() {
    registerFeatureL10n();
    freezeWorld();
  });
  setUp(freezeWorld);

  for (final name in goldenNames()) {
    group('golden $name', () {
      late Map<String, dynamic> g;
      late Map<String, dynamic> ui;
      late Map<String, dynamic> web;
      late AppState state;
      setUpAll(() {
        freezeWorld();
        g = loadGolden(name);
        ui = g['ui'] as Map<String, dynamic>;
        web = g['web'] as Map<String, dynamic>;
        state = goldenState(g);
      });

      List<Map<String, dynamic>> list(String k) => (ui[k] as List).cast<Map<String, dynamic>>();
      Map<String, dynamic> fm(Map<String, dynamic> e) => (e['f'] as Map).cast<String, dynamic>();
      double balOf(String id) => ((web['bals'] as Map)[id] as num?)?.toDouble() ?? 0;
      double dueOf(String id) => ((((ui['nav'] as Map)['wagesDue']) as Map)[id] as num?)?.toDouble() ?? 0;

      test('Staff tab: list order, summary tiles, per-row amounts (all filter combos)', () {
        for (final a in list('staff')) {
          final f = filtersFrom(fm(a), base: 'staff');
          final s = buildStaffListState(state, f);
          final c = a['cap'] as Map<String, dynamic>;
          final l = 'staff ${a['f']}';
          eq(s.rows.map((r) => r.id).toList(), _ids(c['list'] as List), '$l list');
          final sm = c['sm'] as Map<String, dynamic>;
          near(s.wages, sm['wages'], '$l wages');
          near(s.advance, sm['adv'], '$l adv');
          eq(s.today, sm['today'], '$l today');
          eq(s.total, state.employees.length, '$l total');
          eq(s.active + s.inactive, s.total, '$l active+inactive');
          eq(s.inactive, state.employees.where((e) => !e.active).length, '$l inactive');
          for (final r in s.rows) {
            near(r.unpaid, dueOf(r.id), '$l ${r.id} unpaid = Pay/Home wages due');
            near(r.balance, balOf(r.id), '$l ${r.id} balance');
          }
        }
      });

      test('Staff tab tiles equal the sum of the per-person web numbers', () {
        final s = buildStaffListState(state, Filters.forKey('staff'));
        var wages = 0.0, adv = 0.0;
        for (final e in state.employees) {
          wages += dueOf(e.id);
          if (balOf(e.id) < 0) adv += -balOf(e.id);
        }
        near(s.wages, double.parse(wages.toStringAsFixed(2)), 'wages = Σ wages due');
        near(s.advance, double.parse(adv.toStringAsFixed(2)), 'advance = Σ advances');
      });

      test('Employee page numbers (Overview / Attendance / Payments / Report) = web, via the cubit', () async {
        final repo = await repoOf(state);
        for (final a in list('emp')) {
          final id = a['id'] as String;
          final f = filtersFrom(fm(a), base: 'empd');
          final c = EmployeeDetailCubit(repo, id, filters: f);
          final d = c.state.data!;
          final x = d.figures;
          final cap = a['cap'] as Map<String, dynamic>;
          final l = 'emp ${d.employee.name} ${a['f']}';
          final rows = (cap['rows'] as List).cast<List<dynamic>>();
          eq(x.rows.map((r) => r.rec.id).toList(), rows.map((r) => r[0]).toList(), '$l rows');
          for (var i = 0; i < rows.length; i++) {
            near(x.rows[i].a.total, rows[i][1], '$l total ${rows[i][0]}');
            near(x.rows[i].a.wage, rows[i][2], '$l wage ${rows[i][0]}');
            near(x.rows[i].a.allowTotal, rows[i][3], '$l allow ${rows[i][0]}');
            near(x.rows[i].a.ot, rows[i][4], '$l ot ${rows[i][0]}');
          }
          final bs = (cap['bySite'] as List).cast<List<dynamic>>();
          eq(x.bySite.map((s) => s.key).toList(), bs.map((s) => s[0]).toList(), '$l bySite keys');
          for (var i = 0; i < bs.length; i++) {
            eq(x.bySite[i].days, bs[i][2], '$l bySite days');
            near(x.bySite[i].total, bs[i][3], '$l bySite total');
          }
          eq(x.pays.map((p) => p.id).toList(), _ids(cap['pays'] as List), '$l pays');
          eq(x.leaves.map((p) => p.id).toList(), _ids(cap['leaves'] as List), '$l leaves');
          near(x.paid, cap['paid'], '$l paid');
          near(x.earned, cap['earned'], '$l earned');
          near(x.wages, cap['wages'], '$l wages');
          near(x.allow, cap['allow'], '$l allow');
          near(x.ot, cap['ot'], '$l ot');
          near(x.unpaidDays, cap['unpaidDays'], '$l unpaidDays');
          eq(x.totalAll, cap['totalAll'], '$l totalAll');
          eq(d.daysWorked, rows.length, '$l days worked');
          // balance and "to pay" are up to today, equal to Pay / Home
          near(x.balance, balOf(id), '$l balance');
          near(x.toPay, dueOf(id), '$l to pay');
          // earned = wages + allowances + OT
          near(x.earned, double.parse((x.wages + x.allow + x.ot).toStringAsFixed(2)), '$l earned = w+a+ot');
          await c.close();
        }
      });
    });
  }

  group('Report text and tiles = the web Report tab (WhatsApp / Copy text)', () {
    final cases = (jsonDecode(File('test/features/staff/fixtures/web_report_texts.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
    final states = <String, AppState>{};
    test('fixture covers ST (en+ml) and three stress datasets', () {
      expect(cases.length, greaterThan(40));
      expect(cases.map((c) => c['dataset']).toSet(), {'st', 's2_mid', 's7_mixed', 's3_big'});
      expect(cases.where((c) => c['lang'] == 'ml'), isNotEmpty);
    });
    for (final c in cases) {
      final f = (c['f'] as Map).cast<String, dynamic>();
      test('${c['dataset']} ${c['id']} ${c['lang']} $f', () {
        final ds = c['dataset'] as String;
        final state = states.putIfAbsent(ds, () => goldenState(loadGolden(ds)));
        final emp = state.employeeById(c['id'] as String)!;
        L10n.lang = c['lang'] == 'ml' ? AppLang.ml : AppLang.en;
        addTearDown(() => L10n.lang = AppLang.en);
        final d = EmployeeReportData.of(state, emp, filtersFrom(f, base: 'empd'));
        expect(buildEmployeeReportText(d), c['text']);
        final tiles = (c['tiles'] as List).map((e) => (e as List).cast<String>()).toList();
        final mine = reportTiles(d);
        expect(mine.map((x) => x.label).toList(), tiles.map((x) => x[0]).toList());
        expect(mine.map((x) => x.text).toList(), tiles.map((x) => x[1]).toList());
      });
    }
  });
}
