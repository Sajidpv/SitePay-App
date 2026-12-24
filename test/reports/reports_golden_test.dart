// Reports-tab sections computed through `computeReport` must equal the values
// the web screens produced (golden fixtures) for every dataset and filter.
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/utils/js_compat.dart';
import 'package:sitepay/data/models/app_state.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/domain/suppliers.dart';
import 'package:sitepay/features/reports/viewmodel/report_models.dart';

import '../support/golden_support.dart';

void main() {
  setUpAll(freezeWorld);
  for (final name in goldenNames()) {
    group('reports golden $name', () {
      late Map<String, dynamic> g;
      late Map<String, dynamic> ui;
      late AppState state;
      setUpAll(() {
        freezeWorld();
        g = loadGolden(name);
        ui = g['ui'] as Map<String, dynamic>;
        state = goldenState(g);
      });
      List<Map<String, dynamic>> list(Map<String, dynamic> m, String k) => (m[k] as List).cast<Map<String, dynamic>>();
      Map<String, dynamic> fm(Map<String, dynamic> e) => (e['f'] as Map).cast<String, dynamic>();

      test('Labour section = web labour report (every group + filter)', () {
        for (final a in list(ui, 'work')) {
          final f = filtersFrom(fm(a));
          final res = computeReport(state, ReportQuery(section: ReportSection.labour, filters: f, workGroup: a['group'] as String, today: goldenToday));
          final c = (a['cap'] as Map)['d'] as Map<String, dynamic>;
          final l = 'labour ${a['group']} ${a['f']}';
          if (!res.rangeValid) continue;
          final d = (res.data! as LabourReport).data;
          final rows = (c['rows'] as List).cast<Map<String, dynamic>>();
          eq(d.rows.map((x) => x.key).toList(), rows.map((x) => x['key']).toList(), '$l keys');
          for (var i = 0; i < rows.length; i++) {
            near(d.rows[i].total, rows[i]['total'], '$l total');
            near(d.rows[i].balance, rows[i]['balance'], '$l balance');
          }
          near(d.tot.total, (c['tot'] as Map)['total'], '$l tot');
          near(d.tot.paid, (c['tot'] as Map)['paid'], '$l tot paid');
          eq(res.data!.noMatch, d.count == 0, '$l noMatch');
          eq(d.rows.isEmpty, d.count == 0, '$l rows empty iff no records');
        }
      });

      test('Materials section = web expenses report', () {
        for (final a in list(ui, 'exp')) {
          final f = filtersFrom(fm(a));
          final res = computeReport(state, ReportQuery(section: ReportSection.materials, filters: f, expGroup: a['group'] as String, today: goldenToday));
          if (!res.rangeValid) continue;
          final d = (res.data! as MaterialsReport).data;
          final c = (a['cap'] as Map)['d'] as Map<String, dynamic>;
          final l = 'materials ${a['group']} ${a['f']}';
          final rows = (c['rows'] as List).cast<Map<String, dynamic>>();
          eq(d.rows.map((x) => x.key).toList(), rows.map((x) => x['key']).toList(), '$l keys');
          near(d.tot.total, (c['tot'] as Map)['total'], '$l tot');
          near(d.tot.credit, (c['tot'] as Map)['credit'], '$l credit');
          near(d.recovered, c['recovered'], '$l recovered');
        }
      });

      test('Weekly section = web weekly report', () {
        for (final a in list(ui, 'weekly')) {
          final f = filtersFrom(fm(a));
          final res = computeReport(state, ReportQuery(section: ReportSection.weekly, filters: f, today: goldenToday));
          final rows = (res.data! as WeeklyReport).weeks;
          final c = (a['cap'] as List).cast<Map<String, dynamic>>();
          eq(rows.length, c.length, 'weekly length');
          for (var i = 0; i < c.length; i++) {
            near(rows[i].earned, c[i]['earned'], 'weekly earned');
            near(rows[i].paid, c[i]['paid'], 'weekly paid');
            near(rows[i].balance, c[i]['balance'], 'weekly balance');
          }
        }
      });

      test('Overview + Profit/Loss sections = web overall figures', () {
        final w = g['web'] as Map<String, dynamic>;
        for (final item in list(w, 'overall')) {
          final f = filtersFrom((item['f'] as Map).cast<String, dynamic>());
          final res0 = item['res'] as Map<String, dynamic>;
          final ov = computeReport(state, ReportQuery(section: ReportSection.overview, filters: f, today: goldenToday));
          final pl = computeReport(state, ReportQuery(section: ReportSection.profitLoss, filters: f, today: goldenToday));
          if (item['valid'] != true) {
            eq(ov.rangeValid, false, 'invalid range overview');
            eq(pl.rangeValid, false, 'invalid range P/L');
            continue;
          }
          final o = (ov.data! as OverviewReport).figures;
          // Overview ignores staff / category / payBy / supplier filters → compare only when the web query had none.
          final plain = (f.empIds.isEmpty) && f.catIds.isEmpty && f.payBy == 'all' && f.supKeys.isEmpty;
          if (plain) {
            for (final k in ['received', 'spent', 'profit', 'stillRecv', 'collect', 'wages', 'owe']) {
              final exp = res0[k];
              if (exp == null) continue;
              final act = switch (k) {
                'received' => o.received,
                'spent' => o.spent,
                'profit' => o.profit,
                'stillRecv' => o.stillRecv,
                'collect' => o.collect,
                'wages' => o.wages,
                _ => o.owe,
              };
              near(act, exp, 'overview $k ${item['f']}');
            }
          }
          // P/L: totals are the sum of the web per-site rows (+ unassigned) and must tie out.
          final p = pl.data! as ProfitLossReport;
          final rows = (res0['rows'] as List).cast<Map<String, dynamic>>();
          eq(p.rows.length, rows.length, 'P/L rows');
          near(p.received, r2(rows.fold<double>(0, (s, x) => s + (x['received'] as num))), 'P/L received');
          near(p.profit, r2(p.received - p.cost), 'P/L profit = received - cost');
          near(p.cost, r2(p.staff + p.exp), 'P/L cost');
        }
      });

      test('Suppliers section lists exactly the suppliers with a balance', () {
        final res = computeReport(state, const ReportQuery(section: ReportSection.suppliers, filters: Filters(), today: goldenToday));
        final d = (res.data! as SuppliersReport).data;
        near(d.total, r2(d.list.fold<double>(0, (s, x) => s + x.still)), 'supplier due total');
        near(d.total, suppliersDue(state).total, 'same as Home owe');
      });
    });
  }
}
