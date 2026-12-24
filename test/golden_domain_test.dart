// ignore_for_file: avoid_print
// Golden tests: the Dart domain must equal what the real web app computed.
// Fixtures: test/golden/<dataset>.json (tool/golden/extract_web.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/data/models/app_state.dart';
import 'package:sitepay/domain/calc.dart';
import 'package:sitepay/domain/estimates.dart';
import 'package:sitepay/domain/figures.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/domain/history.dart';
import 'package:sitepay/domain/suppliers.dart';
import 'package:sitepay/domain/wages.dart';

import 'support/golden_support.dart';

void main() {
  setUpAll(freezeWorld);
  final names = goldenNames();
  test('fixtures exist for ST and at least 6 stress sets', () {
    expect(names, contains('st'));
    expect(names.length, greaterThanOrEqualTo(7));
  });

  for (final name in names) {
    group('golden $name', () {
      late Map<String, dynamic> g;
      late Map<String, dynamic> w;
      late AppState state;
      late Books books;
      setUpAll(() {
        freezeWorld();
        g = loadGolden(name);
        w = g['web'] as Map<String, dynamic>;
        state = goldenState(g);
        books = Books(state);
      });

      test('calcRec per record + paidOf', () {
        final pinfo = payInfo(state);
        final recs = (w['recs'] as List).cast<Map<String, dynamic>>();
        eq(state.attendance.length, recs.length, 'record count');
        for (var i = 0; i < recs.length; i++) {
          final e = recs[i];
          final rec = state.attendance[i];
          eq(rec.id, e['id'], 'rec id');
          final a = books.calc(rec);
          final id = e['id'];
          near(a.wage, e['wage'], '$id wage');
          near(a.rate, e['rate'], '$id rate');
          near(a.allowTotal, e['allowTotal'], '$id allowTotal');
          near(a.ot, e['ot'], '$id ot');
          near(a.total, e['total'], '$id total');
          final al = (e['allow'] as List).cast<List<dynamic>>();
          eq(a.allow.length, al.length, '$id allow count');
          for (var k = 0; k < al.length; k++) {
            eq(a.allow[k].id, al[k][0], '$id allow id');
            eq(a.allow[k].label, al[k][1], '$id allow label');
            near(a.allow[k].amount, al[k][2], '$id allow amount');
            eq(a.allow[k].extra, al[k][3], '$id allow extra');
          }
          near(paidOf(pinfo, rec, a), e['paid'], '$id paidOf');
        }
      });

      test('employee balances, wagesDue, payInfo', () {
        final bals = balanceMap(state);
        final eb = (w['bals'] as Map).cast<String, dynamic>();
        eq(bals.length, eb.length, 'bals size');
        eb.forEach((k, v) => near(bals[k], v, 'bal $k'));
        final due = wagesDue(state);
        for (final e in state.employees) {
          // wagesDue = max(0, unpaid + balance): recompute from fixtures
          var unpaid = 0.0;
          for (final r in state.attendance) {
            if (r.employeeId == e.id && !r.isPaid) unpaid += books.calc(r).total;
          }
          final expect0 = (unpaid + ((eb[e.id] as num?) ?? 0)).toDouble();
          // Only the shape (positive part) is comparable to the web figure.
          if (due[e.id] != null) near(due[e.id], expect0 > 0 ? expect0 : 0, 'wagesDue ${e.id}');
        }
        final pi = (w['pinfo'] as Map).cast<String, dynamic>();
        final pinfo = payInfo(state);
        eq(pinfo.length, pi.length, 'pinfo size');
        pi.forEach((k, v) {
          final m = v as Map<String, dynamic>;
          final p = pinfo[k]!;
          if (m.containsKey('ratio')) near(p.ratio, m['ratio'], 'pinfo ratio $k');
          if (m.containsKey('flat')) near(p.flat, m['flat'], 'pinfo flat $k');
          if (m.containsKey('none')) eq(p.none, m['none'], 'pinfo none $k');
        });
      });

      test('overallFigures + record/expense matchers + filter summary for every filter', () {
        final list = (w['overall'] as List).cast<Map<String, dynamic>>();
        for (final item in list) {
          final fp = (item['f'] as Map).cast<String, dynamic>();
          final f = filtersFrom(fp);
          final r = periodRange(f);
          final er = item['r'] as Map<String, dynamic>;
          eq(r.from, er['from'], 'range.from $fp');
          eq(r.to, er['to'], 'range.to $fp');
          eq(r.valid, item['valid'], 'range valid $fp');
          final o = overallFigures(state, books.calc, f, r, books.siteSet);
          final res = item['res'] as Map<String, dynamic>;
          final lbl = 'overall $fp';
          for (final k in ['received', 'spent', 'profit', 'stillRecv', 'collect', 'wages', 'owe', 'labour', 'materials', 'other', 'unStaff', 'unExp']) {
            final exp = res[k];
            final act = switch (k) {
              'received' => o.received,
              'spent' => o.spent,
              'profit' => o.profit,
              'stillRecv' => o.stillRecv,
              'collect' => o.collect,
              'wages' => o.wages,
              'owe' => o.owe,
              'labour' => o.labour,
              'materials' => o.materials,
              'other' => o.other,
              'unStaff' => o.unStaff,
              _ => o.unExp,
            };
            if (exp != null) near(act, exp, '$lbl $k');
          }
          eq(o.showUn, res['showUn'], '$lbl showUn');
          (res['byCat'] as Map).forEach((k, v) => near(o.byCat[k], v, '$lbl byCat $k'));
          (res['counts'] as Map?)?.forEach((k, v) => eq(o.counts[k], v, '$lbl counts $k'));
          final rows = (res['rows'] as List).cast<Map<String, dynamic>>();
          eq(o.rows.length, rows.length, '$lbl rows');
          for (var i = 0; i < rows.length; i++) {
            _siteFig(o.rows[i], rows[i], '$lbl row ${rows[i]['site']}');
            eq(o.rows[i].site.id, rows[i]['site'], '$lbl row site');
          }
          final recIds = state.attendance.where((x) => recMatch(x, f, r, books.siteSet)).map((x) => x.id).toList();
          eq(recIds, (item['recIds'] as List).cast<String>(), '$lbl recIds');
          final expIds = state.expenses.where((x) => expMatch(x, f, r, books.siteSet)).map((x) => x.id).toList();
          eq(expIds, (item['expIds'] as List).cast<String>(), '$lbl expIds');
          final sm = (item['summary'] as List).cast<String>();
          eq(filterSummary(f, state), sm[0], '$lbl summary');
          eq(filterSummary(f, state, withCat: true, withPay: true), sm[1], '$lbl summary+cat+pay');
        }
      });

      test('siteFigures for every site and several filters', () {
        final fs = (w['overall'] as List).take(8).map((e) => ((e as Map)['f'] as Map).cast<String, dynamic>()).toList();
        for (final s in (w['sitesFig'] as List).cast<Map<String, dynamic>>()) {
          final site = state.siteById(s['id'] as String)!;
          final figs = (s['figs'] as List).cast<Map<String, dynamic>>();
          for (var i = 0; i < figs.length; i++) {
            final f = filtersFrom(fs[i]);
            final sf = siteFigures(state, books.calc, site, f, periodRange(f), books.siteSet);
            _siteFig(sf, figs[i], 'siteFig ${site.name} ${fs[i]}');
          }
        }
      });

      test('suppliers ledger, suppliersDue, supplier dates', () {
        final ledger = supplierLedger(state);
        final el = (w['ledger'] as List).cast<Map<String, dynamic>>();
        eq(ledger.map((x) => x.key).toList(), el.map((x) => x['key']).toList(), 'ledger order');
        for (var i = 0; i < el.length; i++) {
          final k = el[i]['key'];
          eq(ledger[i].name, el[i]['name'], 'ledger name $k');
          for (final f in ['bought', 'credit', 'paid', 'still', 'advance']) {
            final act = switch (f) {
              'bought' => ledger[i].bought,
              'credit' => ledger[i].credit,
              'paid' => ledger[i].paid,
              'still' => ledger[i].still,
              _ => ledger[i].advance,
            };
            near(act, el[i][f], 'ledger $k $f');
          }
          eq(ledger[i].nBuy, el[i]['nBuy'], 'ledger nBuy $k');
          eq(ledger[i].nPay, el[i]['nPay'], 'ledger nPay $k');
        }
        final d = suppliersDue(state);
        final ed = w['sdue'] as Map<String, dynamic>;
        near(d.total, ed['total'], 'due total');
        near(d.totalCredit, ed['totalCredit'], 'due totalCredit');
        near(d.totalPaid, ed['totalPaid'], 'due totalPaid');
        near(d.advance, ed['advance'], 'due advance');
        eq(d.list.map((x) => x.key).toList(), (ed['list'] as List).cast<String>(), 'due list');
        eq(d.all.map((x) => x.key).toList(), (ed['all'] as List).cast<String>(), 'due all');
        for (final e in (w['supDates'] as List).cast<List<dynamic>>()) {
          final dts = supDates(state, e[0] as String);
          final ed = e[1] as Map<String, dynamic>;
          eq(dts.oldest, ed['oldest'], 'supDates oldest ${e[0]}');
          eq(dts.last, ed['last'], 'supDates last ${e[0]}');
        }
      });

      test('history rows, totals, filters and receipt text (en + ml)', () {
        final hf = (g['histFilters'] as List).cast<Map<String, dynamic>>();
        final hist = (w['hist'] as List).cast<Map<String, dynamic>>();
        eq(hist.length, hf.length, 'hist count');
        for (final h in hist) {
          final fp = (h['f'] as Map).cast<String, dynamic>();
          final f = filtersFrom(fp, base: 'phist');
          final r = histRows(state, f);
          final rows = (h['rows'] as List).cast<List<dynamic>>();
          eq(r.rows.length, rows.length, 'hist $fp rows');
          for (var i = 0; i < rows.length; i++) {
            eq(r.rows[i].id, rows[i][0], 'hist id $fp');
            eq(r.rows[i].kind.name, rows[i][1], 'hist kind $fp');
            eq(r.rows[i].date, rows[i][2], 'hist date $fp');
            near(r.rows[i].amount, rows[i][3], 'hist amount $fp');
            eq(r.rows[i].name, rows[i][4], 'hist name $fp');
          }
          near(r.wages, h['wages'], 'hist wages $fp');
          near(r.sups, h['sups'], 'hist sups $fp');
          near(r.recv, h['recv'], 'hist recv $fp');
          near(r.net, h['net'], 'hist net $fp');
          for (final lang in [AppLang.en, AppLang.ml]) {
            L10n.lang = lang;
            final texts = (h[lang.name] as List).cast<String>();
            for (var i = 0; i < texts.length; i++) {
              eq(receiptText(r.rows[i]), texts[i], 'receipt ${lang.name} ${r.rows[i].id}');
            }
          }
          L10n.lang = AppLang.en;
        }
      });

      test('estimates totals, text, numbering', () {
        for (final e in (w['est'] as List).cast<Map<String, dynamic>>()) {
          final est = state.estimates.firstWhere((x) => x.id == e['id']);
          final t = estimateTotals(est);
          final et = e['totals'] as Map<String, dynamic>;
          near(t.mat, et['mat'], 'est mat');
          eq(t.matUn, et['matUn'], 'est matUn');
          near(t.contractRows, et['contractRows'], 'est contractRows');
          eq(t.conUn, et['conUn'], 'est conUn');
          eq(t.hasLump, et['hasLump'], 'est hasLump');
          near(t.contract, et['contract'], 'est contract');
          near(t.grand, et['grand'], 'est grand');
          eq(estAnyPrice(est), e['anyPrice'], 'est anyPrice');
          final site = state.siteById(est.siteId);
          for (final lang in [AppLang.en, AppLang.ml]) {
            L10n.lang = lang;
            eq(estText(est, site), e[lang.name], 'est text ${lang.name} ${est.no}');
          }
          L10n.lang = AppLang.en;
        }
        eq(estNext(state.estimates), w['estNext'], 'estNext');
        eq(estNext(const []), w['estNextEmpty'], 'estNext empty');
      });
    });
  }

  tearDownAll(() =>
      print('golden domain assertions: $assertions'));
}

void _siteFig(SiteFigures s, Map<String, dynamic> e, String l) {
  near(s.received, e['received'], '$l received');
  near(s.allContract, e['allContract'], '$l allContract');
  near(s.allExtra, e['allExtra'], '$l allExtra');
  near(s.wages, e['wages'], '$l wages');
  near(s.allow, e['allow'], '$l allow');
  near(s.ot, e['ot'], '$l ot');
  near(s.staff, e['staff'], '$l staff');
  near(s.exp, e['exp'], '$l exp');
  near(s.expBill, e['expBill'], '$l expBill');
  (e['byCat'] as Map).forEach((k, v) => near(s.byCat[k], v, '$l byCat $k'));
  near(s.cost, e['cost'], '$l cost');
  near(s.profit, e['profit'], '$l profit');
  near(s.pendingRaw, e['pendingRaw'], '$l pendingRaw');
  near(s.pending, e['pending'], '$l pending');
  near(s.over, e['over'], '$l over');
  near(s.collect, e['collect'], '$l collect');
  if (e.containsKey('contract')) near(s.contract, e['contract'], '$l contract');
  if (e.containsKey('balance')) near(s.balance, e['balance'], '$l balance');
  if (e.containsKey('expected')) near(s.expected, e['expected'], '$l expected');
}
