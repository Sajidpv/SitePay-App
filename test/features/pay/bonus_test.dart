// Bonus / extra on a wage payment: a labour cost of its own (general or of one
// site) that never touches the balance / advance.
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/data/backup_codec.dart';
import 'package:sitepay/data/models/business_details.dart';
import 'package:sitepay/data/models/payout.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/calc.dart';
import 'package:sitepay/domain/figures.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/domain/history.dart';
import 'package:sitepay/domain/home.dart';
import 'package:sitepay/domain/reports.dart';
import 'package:sitepay/domain/site_slices.dart';
import 'package:sitepay/domain/wages.dart';
import 'package:sitepay/features/pay/pay_documents.dart';
import 'package:sitepay/features/pay/viewmodel/pay_dialog_cubit.dart';
import 'package:sitepay/features/pay/viewmodel/to_pay_cubit.dart';
import 'package:sitepay/features/reports/documents/builders/receipt_doc.dart';

import '../../support/app_harness.dart';
import '../../support/golden_support.dart';
import 'pay_support.dart';

const all = Filters();

// ST: Raju (e1) 2 unpaid days = 1600; Biju (e2) 3 days = 2275
Future<SitePayRepository> st() => repoFor(st: true);

OverallFigures overall(SitePayRepository r, [Filters f = all]) {
  final b = Books(r.state);
  return overallFigures(r.state, b.calc, f, periodRange(f), b.siteSet);
}

SiteFigures site(SitePayRepository r, String id) {
  final b = Books(r.state);
  return siteFigures(r.state, b.calc, r.state.siteById(id)!, all, DateRange.none, b.siteSet);
}

double balance(SitePayRepository r, String id) => balanceMap(r.state)[id] ?? 0;

void main() {
  setUp(freezeWorld);

  group('balance and advance', () {
    // the same payment with and without a bonus leaves the same balance
    for (final (label, paid, bal) in [('full', 1600.0, 0.0), ('partial', 1000.0, 600.0), ('advance', 2000.0, -400.0)]) {
      test('$label payment: a bonus changes neither balance nor advance', () async {
        final a = await st(), b = await st();
        expect(a.markPaid(groupOf(a, 'e1'), paid).isOk, isTrue);
        expect(b.markPaid(groupOf(b, 'e1'), paid, bonus: 500).isOk, isTrue);
        expect(balance(a, 'e1'), bal);
        expect(balance(b, 'e1'), bal);
        expect(b.state.payouts.single.carry, a.state.payouts.single.carry);
        expect(wagesDue(b.state), wagesDue(a.state));
        expect(b.state.payouts.single.paidOut, paid + 500);
      });
    }

    test('bonus alone: days stay unpaid, nothing owed or advanced', () async {
      final r = await st();
      final due = wagesDue(r.state)['e1'];
      expect(r.markPaid(groupOf(r, 'e1'), 0, bonus: 500, bonusNote: ' Onam ').isOk, isTrue);
      final p = r.state.payouts.single;
      expect((p.isBonusOnly, p.days, p.due, p.carry, p.bonusNote), (true, 0, 0.0, 0.0, 'Onam'));
      expect(r.state.attendance.any((x) => x.isPaid), isFalse);
      expect(wagesDue(r.state)['e1'], due);
      expect(balance(r, 'e1'), 0);
    });

    test('works with nothing due; an old advance stays as it was', () async {
      final r = await st();
      r.markPaid(groupOf(r, 'e1'), 2000);
      expect(r.markPaid(groupOf(r, 'e1'), 0, bonus: 300).isOk, isTrue);
      expect(balance(r, 'e1'), -400);
      expect(r.state.payouts.last.isBonusOnly, isTrue);
    });

    test('invalid amounts are refused', () async {
      final r = await st();
      final g = groupOf(r, 'e1');
      expect(r.markPaid(g, 0).isOk, isFalse);
      for (final b in [-1.0, double.nan, double.infinity, 1e10]) {
        expect(r.markPaid(g, 1600, bonus: b).isOk, isFalse, reason: '$b');
      }
      expect(r.state.payouts, isEmpty);
    });

    test('undo removes the bonus and its cost', () async {
      final r = await st();
      final before = overall(r).spent;
      r.markPaid(groupOf(r, 'e1'), 1600, bonus: 500);
      expect(overall(r).spent, before + 500);
      r.undoPayout(r.state.payouts.single.id);
      expect(overall(r).spent, before);
    });
  });

  group('cost', () {
    test('general bonus: overall labour up, no site changes', () async {
      final r = await st();
      final o = overall(r);
      final s = {for (final x in r.state.sites) x.id: site(r, x.id).cost};
      r.markPaid(groupOf(r, 'e1'), 1600, bonus: 500);
      final n = overall(r);
      expect(n.labour, o.labour + 500);
      expect(n.unStaff, o.unStaff + 500);
      expect(n.profit, o.profit - 500);
      for (final x in r.state.sites) {
        expect(site(r, x.id).cost, s[x.id]);
      }
    });

    test('site bonus: only that site carries it, and all site views agree', () async {
      final r = await st();
      final o = overall(r), s1 = site(r, 's1'), s2 = site(r, 's2');
      r.markPaid(groupOf(r, 'e1'), 1600, bonus: 500, bonusSiteId: 's1');
      final n = overall(r), x = site(r, 's1');
      expect(n.labour, o.labour + 500);
      expect(n.unStaff, o.unStaff);
      expect((x.bonus, x.staff, x.profit), (500, s1.staff + 500, s1.profit - 500));
      expect(site(r, 's2').cost, s2.cost);
      final st1 = r.state.siteById('s1')!;
      expect(siteStats(r.state, Books(r.state).calc, st1).profit, x.profit);
      expect(siteLabour(r.state, st1, all, DateRange.none).tot.total, x.staff);
      expect(siteReport(r.state, st1, all, DateRange.none, full: true).workersTotal, x.staff);
    });

    test('labour report: every grouping has the same totals as the overview, bonus is always paid', () async {
      final r = await st();
      r.markPaid(groupOf(r, 'e1'), 1000, bonus: 500);
      for (final g in ['emp', 'site', 'day']) {
        final w = workReport(r.state, all, DateRange.none, g);
        expect(w.tot.bonus, 500, reason: g);
        expect(w.tot.total, overall(r).labour, reason: g);
        expect(w.tot.paid, 1500, reason: g);
        expect(w.rows.fold<double>(0, (s, x) => s + x.total), w.tot.total, reason: g);
      }
    });

    test('filters: period, staff, site and unpaid', () async {
      final r = await st();
      r.markPaid(groupOf(r, 'e1'), 1600, bonus: 500, bonusSiteId: 's1');
      double bonus(Filters f) => workReport(r.state, f, periodRange(f), 'emp').tot.bonus;
      expect(bonus(const Filters(period: 'today')), 500); // given on 20 Dec
      expect(bonus(const Filters(period: 'lastmonth')), 0);
      expect(bonus(const Filters(empIds: ['e2'])), 0);
      expect(bonus(const Filters(siteIds: ['s1'])), 500);
      expect(bonus(const Filters(siteIds: ['none'])), 0);
      expect(bonus(const Filters(status: 'unpaid')), 0);
    });

    test('money paid: Home, history, employee', () async {
      final r = await st();
      r.markPaid(groupOf(r, 'e1'), 1600, bonus: 500, bonusNote: 'Onam');
      expect(homeData(r.state).paid, 2100);
      final h = histRows(r.state, all);
      expect(h.wages, 2100);
      expect(histRows(r.state, all.copyWith(q: 'onam')).rows.length, 1);
      final e = employeeReport(r.state, r.state.employeeById('e1')!, DateRange.none);
      expect((e.earned, e.bonus, e.paid, e.balance), (1600, 500, 2100, 0));
    });

    test('deleting the site keeps the bonus as a general cost', () async {
      final r = await st();
      r.markPaid(groupOf(r, 'e1'), 1600, bonus: 500, bonusSiteId: 's1');
      r.deleteSite('s1');
      expect(r.state.payouts.single.bonus, 500);
      expect(r.state.payouts.single.bonusSiteId, isNull);
      expect(overall(r).unStaff, greaterThanOrEqualTo(500));
    });
  });

  group('saved data', () {
    test('survives backup and restore; payments without a bonus keep the old format', () async {
      final r = await st();
      r.markPaid(groupOf(r, 'e1'), 1600, bonus: 500, bonusNote: 'Onam', bonusSiteId: 's1');
      r.markPaid(groupOf(r, 'e2'), 100);
      final back = decodeBackup(encodeBackup(r.state)).state!;
      expect(back.payouts, r.state.payouts);
      expect(r.state.payouts.last.toJson().containsKey('bonus'), isFalse);
    });

    test('bad values in a file are cleaned', () async {
      final r = await st();
      r.markPaid(groupOf(r, 'e1'), 1600, bonus: 500);
      final j = jsonDecode(encodeBackup(r.state)) as Map<String, dynamic>;
      final p = (j['payouts'] as List).single as Map<String, dynamic>;
      Payout load() => decodeBackup(jsonEncode(j)).state!.payouts.single;
      p['bonusSiteId'] = 'gone';
      expect((load().bonus, load().bonusSiteId), (500, null));
      p['bonus'] = -5;
      expect(load().bonus, 0);
    });
  });

  group('receipt', () {
    test('wages + bonus, and bonus alone', () async {
      final r = await st();
      r.markPaid(groupOf(r, 'e1'), 1600, bonus: 500, bonusNote: 'Onam');
      r.markPaid(groupOf(r, 'e2'), 0, bonus: 200);
      final rows = histRows(r.state, all).rows;
      final both = PaymentReceiptData.fromRow(r.state, rows.firstWhere((x) => x.name == 'Raju'));
      expect(buildReceiptText(both), allOf(contains('Bonus ₹500 (Onam)'), contains('Wages paid ₹1,600'), contains('Amount paid: ₹2,100'), contains('Fully paid')));
      final only = PaymentReceiptData.fromRow(r.state, rows.firstWhere((x) => x.name == 'Biju'));
      expect(buildReceiptText(only), allOf(contains('Bonus ₹200'), isNot(contains('Period')), isNot(contains('Total due'))));
      expect(only.lines().map((l) => l.label), isNot(contains('Period')));
      for (final d in [both, only]) {
        expect(buildReceiptDoc(d, const BusinessDetails()).blocks, isNotEmpty);
      }
    });
  });

  test('form: wages + bonus, bonus alone, invalid bonus', () async {
    final r = await st();
    final c = PayDialogCubit(PayTarget(group: groupOf(r, 'e1'), note: '', other: 0, siteIds: const []));
    addTearDown(c.close);
    c.setBonus('500');
    expect(c.state.handOver, 2100);
    expect(c.prepare(), const PayConfirm(paid: 1600, rest: 0, bonus: 500));
    c.partial();
    expect(c.state.bonusOnly, isTrue);
    expect(c.prepare(), const PayConfirm(paid: 0, rest: 0, bonus: 500, bonusOnly: true));
    c.setBonus('');
    expect(c.prepare(), isNull);
    c.setBonus('1.2.3');
    c.full();
    expect(c.prepare(), isNull);
    expect(c.state.bonusError, isNotNull);
  });

  for (final (lang, dark) in [(AppLang.en, false), (AppLang.ml, true)]) {
    testWidgets('pay a bonus for a site from Pay employee, ${lang.name} 360 px', (t) async {
      final h = await pumpApp(t, size: const Size(360, 1700), location: '/add/pay-employee?employeeId=e1', extra: {'sitepay_lang': lang.name, 'sitepay_theme': dark ? 'dark' : 'light'});
      Finder key(String k) => find.byKey(ValueKey(k));
      await t.tap(key('pay-next'));
      await t.pumpAndSettle();
      expect(key('pay-bonus-site'), findsNothing);
      await t.enterText(key('pay-bonus'), '500');
      await t.pumpAndSettle();
      await t.enterText(key('pay-bonus-note'), 'Onam');
      await t.tap(key('pay-bonus-site'));
      await t.pumpAndSettle();
      await t.tap(find.text('Villa Kochi').last);
      await t.pumpAndSettle();
      expect(t.widget<Text>(key('pay-hand-over')).data, contains('₹2,100'));
      await t.tap(key('pay-submit'));
      await t.pumpAndSettle();
      expect(find.textContaining('₹500'), findsWidgets);
      await t.tap(find.text(lang == AppLang.ml ? 'കൊടുത്തതായി രേഖപ്പെടുത്തുക' : 'Mark paid').last);
      await t.pumpAndSettle();
      final p = h.repo.state.payouts.single;
      expect((p.amount, p.bonus, p.bonusNote, p.bonusSiteId, p.carry), (1600, 500, 'Onam', 's1', 0));
      expect(t.takeException(), isNull);
    });
  }
}
