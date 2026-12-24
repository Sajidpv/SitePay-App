// ignore_for_file: avoid_print
// Screen-level golden tests: values the real web screens computed (captured
// from the running React app) must equal the Dart view-model functions.
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/data/models/app_state.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/domain/home.dart';
import 'package:sitepay/domain/lists.dart';
import 'package:sitepay/domain/reports.dart';
import 'package:sitepay/domain/wages.dart';

import 'support/golden_support.dart';

List<String> _ids(Iterable<Object?> l) => l.map((e) => e! as String).toList();
String _hex(int c) => '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

void main() {
  setUpAll(freezeWorld);
  for (final name in goldenNames()) {
    group('ui golden $name', () {
      late Map<String, dynamic> g;
      late Map<String, dynamic> ui;
      late AppState state;
      setUpAll(() {
        freezeWorld();
        g = loadGolden(name);
        ui = g['ui'] as Map<String, dynamic>;
        state = goldenState(g);
      });

      List<Map<String, dynamic>> list(String k) => (ui[k] as List).cast<Map<String, dynamic>>();
      Map<String, dynamic> fm(Map<String, dynamic> e) => (e['f'] as Map).cast<String, dynamic>();

      test('nav badges', () {
        final n = ui['nav'] as Map<String, dynamic>;
        final b = navBadges(state);
        eq(b.unmarked, n['unmarked'], 'unmarked');
        eq(b.payN, n['payN'], 'payN');
        eq(b.shopsDue, n['supN'], 'supN');
        final due = wagesDue(state);
        final web = (n['wagesDue'] as Map).cast<String, dynamic>();
        eq(due.entries.where((e) => e.value > 0).length, web.entries.where((e) => (e.value as num) > 0).length, 'people due');
        web.forEach((k, v) => near(due[k], v, 'wagesDue $k'));
      });

      test('Home: summary, today card, home data', () {
        for (final h in list('home')) {
          final range = h['range'] as String;
          final s = homeSummary(state, range: range);
          final ws = h['summary'] as Map<String, dynamic>;
          for (final which in ['cur', 'all']) {
            final o = which == 'cur' ? s.cur : s.all;
            final e = ws[which] as Map<String, dynamic>;
            near(o.received, e['received'], '$range $which received');
            near(o.spent, e['spent'], '$range $which spent');
            near(o.profit, e['profit'], '$range $which profit');
            near(o.wages, e['wages'], '$range $which wages');
            near(o.owe, e['owe'], '$range $which owe');
            near(o.collect, e['collect'], '$range $which collect');
            near(o.stillRecv, e['stillRecv'], '$range $which stillRecv');
          }
          eq(s.nProfit, ws['nProfit'], 'nProfit');
          eq(s.nLoss, ws['nLoss'], 'nLoss');
          eq(s.nSites, ws['nSites'], 'nSites');
          eq(s.attention.map((a) => [a.kind, a.text]).toList(), (ws['attn'] as List).take(3).toList(), '$range attention');

          final td = todayData(state);
          final wt = h['today'] as Map<String, dynamic>;
          eq(td.recs.map((r) => r.id).toList(), _ids(wt['recs'] as List), 'today recs');
          near(td.wages, wt['wages'], 'today wages');
          near(td.ot, wt['ot'], 'today ot');
          eq(td.active, wt['active'], 'today active');
          eq(td.absent, wt['absent'], 'today absent');
          eq(td.unmarked, wt['unmarked'], 'today unmarked');

          final hd = homeData(state, range: range);
          final wh = h['home'] as Map<String, dynamic>;
          near(hd.cur.spent, wh['spent'], 'home spent');
          near(hd.cur.labour, wh['labour'], 'home labour');
          near(hd.sup.total, (wh['sup'] as Map)['total'], 'home sup total');
          eq(hd.sup.list.length, (wh['sup'] as Map)['n'], 'home sup n');
          near(hd.paid, wh['paid'], 'home paid');
          eq(hd.dueIds, _ids(wh['dueIds'] as List), 'home dueIds');
          near(hd.dueTotal, wh['dueTotal'], 'home dueTotal');
          eq(hd.sitesBy.map((x) => x.site.id).toList(), _ids(wh['sitesBy'] as List), 'home sitesBy');
          eq(hd.usual, wh['usual'], 'home usual');
          eq(hd.todayCount, wh['todayCount'], 'home todayCount');
          eq(hd.hasAny, wh['hasAny'], 'hasAny');
          eq(hd.hasMoney, wh['hasMoney'], 'hasMoney');
          final days = (wh['days30'] as List).cast<Map<String, dynamic>>();
          eq(hd.days30.length, days.length, 'days30 length');
          for (var i = 0; i < days.length; i++) {
            eq(hd.days30[i].date, days[i]['date'], 'day date');
            near(hd.days30[i].cost, days[i]['cost'], 'day cost ${days[i]['date']}');
            eq(hd.days30[i].count, days[i]['count'], 'day count ${days[i]['date']}');
          }
          eq(hd.insights.map((x) => [x.kind, x.text]).toList(), wh['insights'], '$range insights');
          final sl = (wh['slices'] as List).cast<List<dynamic>>();
          eq(hd.slices.map((x) => x.label).toList(), sl.map((x) => x[0]).toList(), 'slice labels');
          for (var i = 0; i < sl.length; i++) {
            near(hd.slices[i].value, sl[i][1], 'slice ${sl[i][0]}');
          }
        }
      });

      test('Attendance day view', () {
        for (final a in list('att')) {
          final f = filtersFrom(fm(a), base: 'att');
          final v = attendanceDay(state, a['date'] as String, f);
          final c = a['cap'] as Map<String, dynamic>;
          final l = '${a['date']} ${a['f']}';
          eq(v.emps.map((e) => e.id).toList(), _ids(c['emps'] as List), 'att emps $l');
          eq(v.allEmps.map((e) => e.id).toList(), _ids(c['allEmps'] as List), 'att allEmps $l');
          eq(v.nAbsent, c['nAbsent'], 'att nAbsent $l');
          eq(v.nUnmarked, c['nUnmarked'], 'att nUnmarked $l');
          near(v.dayTotal, c['dayTotal'], 'att dayTotal $l');
          eq(v.activeCount, c['activeCount'], 'att activeCount $l');
          eq(v.recs.length, c['nRecs'], 'att nRecs $l');
        }
      });

      test('Calendar month grid', () {
        for (final a in list('cal')) {
          final c = a['cap'] as Map<String, dynamic>;
          final f = filtersFrom(fm(a), base: 'cal');
          final v = calendarMonth(state, f, c['y'] as int, (c['m'] as int) + 1);
          final cells = (c['cells'] as List).cast<List<dynamic>>();
          final l = 'cal ${c['y']}-${c['m']} ${a['f']}';
          eq(v.cells.length, cells.length, '$l cells');
          for (var i = 0; i < cells.length; i++) {
            eq(v.cells[i].ds, cells[i][0], '$l ds');
            eq(v.cells[i].n, cells[i][1], '$l n ${cells[i][0]}');
            eq(v.cells[i].inMonth, cells[i][2], '$l inMonth ${cells[i][0]}');
            eq(v.cells[i].sites, _ids(cells[i][3] as List), '$l sites ${cells[i][0]}');
          }
          final m = c['month'] as Map<String, dynamic>;
          eq(v.n, m['n'], '$l month n');
          near(v.amt, m['amt'], '$l month amt');
          eq(v.used, _ids(m['used'] as List), '$l used');
          eq({for (final e in v.colorOf.entries) e.key: _hex(e.value)}, (c['colorOf'] as Map).cast<String, dynamic>(), '$l colors');
        }
      });

      test('Sites list and totals', () {
        for (final a in list('sites')) {
          final v = sitesList(state, filtersFrom(fm(a), base: 'sites'));
          final c = a['cap'] as Map<String, dynamic>;
          eq(v.shown.map((s) => s.id).toList(), _ids(c['shown'] as List), 'sites shown ${a['f']}');
          final t = c['totals'] as Map<String, dynamic>;
          near(v.received, t['received'], 'sites received ${a['f']}');
          near(v.balance, t['balance'], 'sites balance ${a['f']}');
          near(v.recover, t['recover'], 'sites recover ${a['f']}');
        }
      });

      test('Staff list and summary', () {
        for (final a in list('staff')) {
          final v = staffList(state, filtersFrom(fm(a), base: 'staff'));
          final c = a['cap'] as Map<String, dynamic>;
          eq(v.list.map((e) => e.id).toList(), _ids(c['list'] as List), 'staff list ${a['f']}');
          final sm = c['sm'] as Map<String, dynamic>;
          near(v.wages, sm['wages'], 'staff wages');
          near(v.adv, sm['adv'], 'staff adv');
          eq(v.today, sm['today'], 'staff today');
        }
      });

      test('Employee detail report', () {
        for (final a in list('emp')) {
          final emp = state.employeeById(a['id'] as String)!;
          final f = filtersFrom(fm(a), base: 'empd');
          final r = periodRange(f);
          final d = employeeReport(state, emp, r);
          final c = a['cap'] as Map<String, dynamic>;
          final l = 'emp ${emp.name} ${a['f']}';
          final rows = (c['rows'] as List).cast<List<dynamic>>();
          eq(d.rows.map((x) => x.rec.id).toList(), rows.map((x) => x[0]).toList(), '$l rows');
          for (var i = 0; i < rows.length; i++) {
            near(d.rows[i].a.total, rows[i][1], '$l total ${rows[i][0]}');
            near(d.rows[i].a.wage, rows[i][2], '$l wage ${rows[i][0]}');
            near(d.rows[i].a.allowTotal, rows[i][3], '$l allow ${rows[i][0]}');
            near(d.rows[i].a.ot, rows[i][4], '$l ot ${rows[i][0]}');
          }
          final bs = (c['bySite'] as List).cast<List<dynamic>>();
          eq(d.bySite.map((x) => x.key).toList(), bs.map((x) => x[0]).toList(), '$l bySite keys');
          for (var i = 0; i < bs.length; i++) {
            eq(d.bySite[i].days, bs[i][2], '$l bySite days');
            near(d.bySite[i].total, bs[i][3], '$l bySite total');
          }
          eq(d.pays.map((p) => p.id).toList(), _ids(c['pays'] as List), '$l pays');
          eq(d.leaves.map((p) => p.id).toList(), _ids(c['leaves'] as List), '$l leaves');
          near(d.paid, c['paid'], '$l paid');
          near(d.earned, c['earned'], '$l earned');
          near(d.wages, c['wages'], '$l wages');
          near(d.allow, c['allow'], '$l allow');
          near(d.ot, c['ot'], '$l ot');
          near(d.unpaidDays, c['unpaidDays'], '$l unpaidDays');
          eq(d.totalAll, c['totalAll'], '$l totalAll');
        }
      });

      test('Pay screen (to-pay view, shops due)', () {
        for (final a in list('topay')) {
          final f = filtersFrom(fm(a), base: 'pay');
          final v = toPayView(state, f);
          final c = a['cap'] as Map<String, dynamic>;
          final l = 'pay ${a['f']}';
          final groups = (c['groups'] as List).cast<Map<String, dynamic>>();
          eq(v.groups.length, groups.length, '$l groups');
          for (var i = 0; i < groups.length; i++) {
            final x = v.groups[i];
            final e = groups[i];
            eq(x.emp.id, e['id'], '$l group id');
            eq(x.recs.length, e['n'], '$l n');
            near(x.wages, e['wages'], '$l wages');
            near(x.allowTotal, e['allowTotal'], '$l allowTotal');
            near(x.ot, e['ot'], '$l ot');
            near(x.otHours, e['otHours'], '$l otHours');
            near(x.otFixed, e['otFixed'], '$l otFixed');
            eq(x.nHrs, e['nHrs'], '$l nHrs');
            eq(x.nAmt, e['nAmt'], '$l nAmt');
            near(x.total, e['total'], '$l total');
            eq(x.from, e['from'], '$l from');
            eq(x.to, e['to'], '$l to');
            near(x.bal, e['bal'], '$l bal');
            near(x.due, e['due'], '$l due');
            final al = (e['allow'] as Map).cast<String, dynamic>();
            eq(x.allow.keys.toSet(), al.keys.toSet(), '$l allow keys');
            al.forEach((k, val) => near(x.allow[k], val, '$l allow $k'));
          }
          eq(v.dueList.map((x) => x.emp.id).toList(), _ids(c['dueList'] as List), '$l dueList');
          eq(v.doneList.map((x) => x.emp.id).toList(), _ids(c['doneList'] as List), '$l doneList');
          final po = (c['paidOnly'] as List).cast<List<dynamic>>();
          eq(v.paidOnly.map((x) => x.emp.id).toList(), po.map((x) => x[0]).toList(), '$l paidOnly ids');
          for (var i = 0; i < po.length; i++) {
            near(v.paidOnly[i].amt, po[i][1], '$l paidOnly amt');
          }
          (c['unpaidAll'] as Map).forEach((k, val) => eq(v.unpaidAll[k], val, '$l unpaidAll $k'));
          (c['paidBy'] as Map).forEach((k, val) => near(v.paidBy[k], val, '$l paidBy $k'));
          near(v.grand, c['grand'], '$l grand');
          near(v.advTotal, c['advTotal'], '$l advTotal');
          eq(v.advN, c['advN'], '$l advN');
          eq(v.anyUnpaid, c['anyUnpaid'], '$l anyUnpaid');
          eq(v.nDone, c['nDone'], '$l nDone');
          eq(v.supDue.map((x) => x.key).toList(), _ids(c['supDue'] as List), '$l supDue');
          eq(v.supAdv.map((x) => x.key).toList(), _ids(c['supAdv'] as List), '$l supAdv');
          near(v.supTotal, c['supTotal'], '$l supTotal');
        }
      });

      test('Reports: labour', () {
        for (final a in list('work')) {
          final f = filtersFrom(fm(a));
          final d = workReport(state, f, periodRange(f), a['group'] as String);
          final c = (a['cap'] as Map)['d'] as Map<String, dynamic>;
          final l = 'work ${a['group']} ${a['f']}';
          final rows = (c['rows'] as List).cast<Map<String, dynamic>>();
          eq(d.rows.map((x) => x.key).toList(), rows.map((x) => x['key']).toList(), '$l keys');
          for (var i = 0; i < rows.length; i++) {
            final x = d.rows[i];
            final e = rows[i];
            eq(x.label, e['label'], '$l label');
            eq(x.days, e['days'], '$l days');
            near(x.wages, e['wages'], '$l wages');
            near(x.allow, e['allow'], '$l allow');
            near(x.ot, e['ot'], '$l ot');
            near(x.total, e['total'], '$l total');
            near(x.paid, e['paid'], '$l paid');
            near(x.balance, e['balance'], '$l balance');
          }
          final t = c['tot'] as Map<String, dynamic>;
          eq(d.tot.days, t['days'], '$l tot days');
          near(d.tot.wages, t['wages'], '$l tot wages');
          near(d.tot.allow, t['allow'], '$l tot allow');
          near(d.tot.ot, t['ot'], '$l tot ot');
          near(d.tot.total, t['total'], '$l tot total');
          near(d.tot.paid, t['paid'], '$l tot paid');
          near(d.tot.balance, t['balance'], '$l tot balance');
          eq(d.nFull, c['nFull'], '$l nFull');
          eq(d.nEmps, c['nEmps'], '$l nEmps');
          eq(d.count, c['count'], '$l count');
          final ch = (c['chart'] as List).cast<Map<String, dynamic>>();
          eq(d.chart.map((x) => x.label).toList(), ch.map((x) => x['label']).toList(), '$l chart labels');
          for (var i = 0; i < ch.length; i++) {
            near(d.chart[i].value, ch[i]['value'], '$l chart value');
          }
        }
      });

      test('Reports: materials & costs', () {
        for (final a in list('exp')) {
          final f = filtersFrom(fm(a));
          final d = expensesReport(state, f, periodRange(f), a['group'] as String);
          final c = (a['cap'] as Map)['d'] as Map<String, dynamic>;
          final l = 'exp ${a['group']} ${a['f']}';
          final rows = (c['rows'] as List).cast<Map<String, dynamic>>();
          eq(d.rows.map((x) => x.key).toList(), rows.map((x) => x['key']).toList(), '$l keys');
          for (var i = 0; i < rows.length; i++) {
            eq(d.rows[i].label, rows[i]['label'], '$l label');
            eq(d.rows[i].count, rows[i]['count'], '$l count');
            near(d.rows[i].total, rows[i]['total'], '$l total');
            near(d.rows[i].rec, rows[i]['rec'], '$l rec');
            near(d.rows[i].credit, rows[i]['credit'], '$l credit');
            near(d.rows[i].our, rows[i]['our'], '$l our');
          }
          final t = c['tot'] as Map<String, dynamic>;
          eq(d.tot.count, t['count'], '$l tot count');
          near(d.tot.total, t['total'], '$l tot total');
          near(d.tot.rec, t['rec'], '$l tot rec');
          near(d.tot.credit, t['credit'], '$l tot credit');
          near(d.tot.our, t['our'], '$l tot our');
          final out = (c['out'] as List).cast<List<dynamic>>();
          eq(d.out.map((x) => x.site.id).toList(), out.map((x) => x[0]).toList(), '$l out sites');
          for (var i = 0; i < out.length; i++) {
            near(d.out[i].amt, out[i][1], '$l out amt');
          }
          near(d.outTotal, c['outTotal'], '$l outTotal');
          near(d.recovered, c['recovered'], '$l recovered');
          eq(d.count, c['count'], '$l count');
        }
      });

      test('Reports: weekly', () {
        for (final a in list('weekly')) {
          final f = filtersFrom(fm(a));
          final rows = weeklyReport(state, f);
          final c = (a['cap'] as List).cast<Map<String, dynamic>>();
          final l = 'weekly ${a['f']}';
          eq(rows.length, c.length, '$l length');
          for (var i = 0; i < c.length; i++) {
            eq(rows[i].range.from, c[i]['from'], '$l from');
            eq(rows[i].range.to, c[i]['to'], '$l to');
            eq(rows[i].n, c[i]['n'], '$l n');
            eq(rows[i].nPaid, c[i]['nPaid'], '$l nPaid');
            near(rows[i].earned, c[i]['earned'], '$l earned');
            near(rows[i].paid, c[i]['paid'], '$l paid');
            near(rows[i].balance, c[i]['balance'], '$l balance');
          }
        }
      });

      test('Reports: site profit / loss', () {
        for (final a in list('siteRep')) {
          final site = state.siteById(a['id'] as String)!;
          final f = filtersFrom(fm(a));
          final d = siteReport(state, site, f, periodRange(f));
          final c = a['cap'] as Map<String, dynamic>;
          final l = 'siteRep ${site.name} ${a['f']}';
          final ge = c['g'] as Map<String, dynamic>;
          near(d.g.received, ge['received'], '$l received');
          near(d.g.staff, ge['staff'], '$l staff');
          near(d.g.exp, ge['exp'], '$l exp');
          near(d.g.cost, ge['cost'], '$l cost');
          near(d.g.profit, ge['profit'], '$l profit');
          near(d.g.pendingRaw, ge['pendingRaw'], '$l pendingRaw');
          eq(d.receipts.map((x) => x.id).toList(), _ids(c['receipts'] as List), '$l receipts');
          eq(d.exps.map((x) => x.id).toList(), _ids(c['exps'] as List), '$l exps');
        }
      });

      test('Reports: supplier detail', () {
        for (final a in list('supDetail')) {
          final c = a['cap'] as Map<String, dynamic>;
          final d = supplierDetail(state, c['k'] as String, const Filters(), DateRange.none);
          final s = c['sup'] as Map<String, dynamic>;
          near(d.sup!.still, s['still'], 'sup still');
          near(d.sup!.credit, s['credit'], 'sup credit');
          near(d.sup!.paid, s['paid'], 'sup paid');
          near(d.sup!.advance, s['advance'], 'sup advance');
          eq(d.buys.map((x) => x.id).toList(), _ids(c['buys'] as List), 'sup buys');
          eq(d.pays.map((x) => x.id).toList(), _ids(c['pays'] as List), 'sup pays');
        }
      });
    });
  }

  tearDownAll(() => print('golden ui assertions: $assertions'));
}
