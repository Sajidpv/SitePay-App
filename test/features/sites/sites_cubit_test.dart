// ignore_for_file: unawaited_futures
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/utils/dates.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/domain/inputs.dart';
import 'package:sitepay/features/sites/viewmodel/site_data.dart';
import 'package:sitepay/features/sites/viewmodel/sites_cubit.dart';

import '../../support/golden_support.dart';
import '../feature_support.dart';

void main() {
  late SitePayRepository repo;
  setUp(() async => repo = await stRepo());

  group('SitesCubit (Sites tab)', () {
    test('starts on the web default filter (Active) with ST figures per card', () {
      final c = SitesCubit(repo);
      expect(c.state.filters.status, 'active');
      expect(c.state.cards.map((x) => x.site.id), ['s1', 's2', 's3']);
      final villa = c.state.cards.first;
      expect(villa.site.name, 'Villa Kochi');
      expect(villa.money.received, 25000);
      expect(villa.money.labour, 1675);
      expect(villa.money.expenses, 12000);
      expect(villa.money.profit, 11325);
      expect(villa.money.balance, 75000);
      expect(villa.money.contractPct, 25);
      expect(c.state.received, 59000);
      expect(c.state.total, 3);
      expect(c.state.counts['all'], 3);
      expect(c.state.counts['active'], 3);
      c.close();
    });

    test('totals: contract balance and to-recover come from sitesList', () {
      final c = SitesCubit(repo);
      expect(c.state.recover, 14000); // Shop Thrissur 5,000 + Flat Aluva 9,000
      expect(c.state.balance, 75000 + 30000);
      c.close();
    });

    blocTest<SitesCubit, SitesState>(
      'status / type / search / due filters narrow the list and clear restores it',
      build: () => SitesCubit(repo),
      act: (c) {
        c.setType('normal');
        c.setType('all');
        c.setQuery('villa');
        c.setQuery('');
        c.toggleDue();
        c.toggleDue();
        c.clearFilters();
      },
      verify: (c) {
        expect(c.state.filters, Filters.forKey('sites'));
      },
      expect: () => [
        isA<SitesState>().having((s) => s.cards.map((x) => x.site.id).toList(), 'normal only', ['s2']),
        isA<SitesState>().having((s) => s.cards.length, 'all types', 3),
        isA<SitesState>().having((s) => s.cards.map((x) => x.site.name).toList(), 'search', ['Villa Kochi']),
        isA<SitesState>().having((s) => s.cards.length, 'no search', 3),
        isA<SitesState>().having((s) => s.cards.map((x) => x.site.id).toList(), 'balance due', ['s1', 's3']),
        isA<SitesState>().having((s) => s.cards.length, 'due off', 3),
      ],
    );

    test('no match vs empty book', () async {
      final c = SitesCubit(repo);
      c.setQuery('zzz');
      expect(c.state.noMatch, isTrue);
      expect(c.state.isEmpty, isFalse);
      c.close();
      final e = SitesCubit(await emptyRepo());
      expect(e.state.isEmpty, isTrue);
      expect(e.state.noMatch, isFalse);
      e.close();
    });

    test('status filter keeps counts of every status', () {
      repo.setSiteStatus('s2', const SiteStatusInput(status: 'onhold', date: '2026-12-20', reason: 'rain'));
      final c = SitesCubit(repo);
      expect(c.state.counts['onhold'], 1);
      expect(c.state.cards.map((x) => x.site.id), ['s1', 's3']);
      c.setStatus('onhold');
      expect(c.state.cards.single.site.id, 's2');
      expect(c.state.cards.single.status, 'onhold');
      c.setStatus('all');
      expect(c.state.cards.length, 3);
      c.close();
    });

    test('cards follow repository changes (new receipt)', () async {
      final c = SitesCubit(repo);
      repo.addReceipt(const ReceiptInput(siteId: 's1', amount: '1000', date: '2026-12-20'));
      await Future<void>.delayed(Duration.zero);
      expect(c.state.cards.first.money.received, 26000);
      expect(c.state.cards.first.money.balance, 74000);
      c.close();
    });
  });

  group('delete site (cascade through the repository)', () {
    test('plan counts receipts, expenses, credit purchases, estimates and attendance', () {
      final c = SitesCubit(repo);
      final p = c.deletePlan('s1')!;
      expect(p.receipts, 1);
      expect(p.expenses, 1);
      expect(p.attendance, 2);
      expect(p.creditCount, 1);
      expect(p.creditAmount, 12000);
      expect(p.creditShops, ['Sharma Traders']);
      final lines = p.lines;
      expect(lines.first, contains('payments received (1) and expenses (1)'));
      expect(lines.any((l) => l.contains('Credit purchases (1, ₹12,000) from Sharma Traders go too, so what you owe that shop goes down.')), isTrue);
      expect(lines.last, contains('Attendance records (2) stay'));
      c.close();
    });

    test('deleteSite removes receipts, expenses, estimates; attendance stays but loses its site', () async {
      final r = await goldenRepo('s1_small');
      final s0 = r.state;
      final site = s0.sites.firstWhere((s) => s0.estimates.any((e) => e.siteId == s.id));
      final nAtt = s0.attendance.where((a) => a.siteId == site.id).length;
      final nEst = s0.estimates.where((e) => e.siteId == site.id).length;
      final c = SitesCubit(r);
      final plan = c.deletePlan(site.id)!;
      expect(plan.estimates, nEst);
      expect(plan.attendance, nAtt);
      c.deleteSite(site.id);
      final s1 = r.state;
      expect(s1.sites.any((s) => s.id == site.id), isFalse);
      expect(s1.siteReceipts.where((x) => x.siteId == site.id), isEmpty);
      expect(s1.expenses.where((x) => x.siteId == site.id), isEmpty);
      expect(s1.estimates.where((x) => x.siteId == site.id), isEmpty);
      expect(s1.attendance.length, s0.attendance.length, reason: 'attendance rows stay');
      expect(s1.attendance.where((a) => a.siteId == site.id), isEmpty);
      expect(s1.attendance.where((a) => a.siteId == null).length, s0.attendance.where((a) => a.siteId == null).length + nAtt);
      expect(s1.employees.length, s0.employees.length);
      c.close();
    });

    test('deletePlan of an unknown site is null', () {
      final c = SitesCubit(repo);
      expect(c.deletePlan('nope'), isNull);
      c.close();
    });
  });

  group('status change', () {
    test('changeStatus writes status, date and reason; unknown site / empty date fail with the web message', () {
      final c = SitesCubit(repo);
      final ok = c.changeStatus('s1', const SiteStatusInput(status: 'completed', date: '2026-12-20', reason: 'handed over'));
      expect(ok.isOk, isTrue);
      final s = repo.state.siteById('s1')!;
      expect((s.status, s.statusDate, s.statusReason), ('completed', '2026-12-20', 'handed over'));
      expect(c.changeStatus('s1', const SiteStatusInput(status: 'active', date: '')).error, 'Pick a date.');
      expect(c.changeStatus('nope', const SiteStatusInput(status: 'active', date: '2026-12-20')).error, 'Site not found.');
      c.close();
    });

    test('reopen sets Active, today and clears the note', () {
      repo.setSiteStatus('s1', const SiteStatusInput(status: 'cancelled', date: '2026-12-01', reason: 'x'));
      repo.reopenSite('s1');
      final s = repo.state.siteById('s1')!;
      expect((s.status, s.statusDate, s.statusReason), ('active', todayStr(), ''));
    });
  });

  group('SiteMoney equals the web figures', () {
    test('Villa Kochi: received 25,000, labour 1,675, expenses 12,000, profit 11,325, balance 75,000', () {
      final m = SiteMoney.of(repo.state, repo.state.siteById('s1')!);
      expect(m.received, 25000);
      expect(m.labour, 1675);
      expect(m.expenses, 12000);
      expect(m.profit, 11325);
      expect(m.balance, 75000);
      expect(m.cost, 13675);
      expect(m.expected, 86325);
    });
  });

  for (final name in goldenNames()) {
    test('golden $name: every site card figure equals the web', () async {
      final g = loadGolden(name);
      final w = g['web'] as Map<String, dynamic>;
      final r = await goldenRepo(name);
      final state = r.state;
      final first = ((w['overall'] as List).first as Map)['f'] as Map;
      final f = filtersFrom(first.cast<String, dynamic>());
      for (final s in (w['sitesFig'] as List).cast<Map<String, dynamic>>()) {
        final e = (s['figs'] as List).first as Map<String, dynamic>;
        final site = state.siteById(s['id'] as String)!;
        final m = SiteMoney.of(state, site, filters: f, range: periodRange(f));
        final l = '$name ${site.name}';
        near(m.received, e['received'], '$l received');
        near(m.labour, e['staff'], '$l labour');
        near(m.expenses, e['exp'], '$l expenses');
        near(m.cost, e['cost'], '$l cost');
        near(m.profit, e['profit'], '$l profit');
        near(m.recover, e['pending'], '$l recover');
        near(m.over, e['over'], '$l over');
        if (e.containsKey('balance')) near(m.balance, e['balance'], '$l balance');
        if (e.containsKey('contract')) near(m.contract, e['contract'], '$l contract');
      }
      // Sites tab: shown ids + totals for every captured filter
      for (final a in (g['ui'] as Map)['sites'] as List) {
        final fm = ((a as Map)['f'] as Map).cast<String, dynamic>();
        final c = SitesCubit(r, filters: filtersFrom(fm, base: 'sites'));
        final cap = a['cap'] as Map<String, dynamic>;
        expect(c.state.cards.map((x) => x.site.id).toList(), (cap['shown'] as List).cast<String>(), reason: '$name sites $fm');
        final t = cap['totals'] as Map<String, dynamic>;
        near(c.state.received, t['received'], '$name tab received');
        near(c.state.balance, t['balance'], '$name tab balance');
        near(c.state.recover, t['recover'], '$name tab recover');
        await c.close();
      }
    });
  }

  test('SiteDeletePlan.of wording for several shops and a single estimate', () async {
    final r = await stRepo();
    r.addExpense(const ExpenseInput(siteId: 's1', amount: '500', date: '2026-12-20', supplier: 'Nair Hardware', payMode: 'credit'));
    final p = SiteDeletePlan.of(r.state, r.state.siteById('s1')!);
    expect(p.creditShops.length, 2);
    expect(p.lines.any((l) => l.contains('what you owe those shops goes down')), isTrue);
    r.saveEstimate(
      const EstimateDraft(
        date: '2026-12-20',
        mats: [EstMaterialDraft(name: 'Sand', qty: '1')],
      ),
      siteId: 's1',
    );
    final p2 = SiteDeletePlan.of(r.state, r.state.siteById('s1')!);
    expect(p2.lines.any((l) => l == 'Its 1 saved estimate is deleted too.'), isTrue);
  });
}
