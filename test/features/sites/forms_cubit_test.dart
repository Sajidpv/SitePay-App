// ignore_for_file: unawaited_futures
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/inputs.dart';
import 'package:sitepay/features/sites/viewmodel/expense_form_cubit.dart';
import 'package:sitepay/features/sites/viewmodel/receipt_form_cubit.dart';
import 'package:sitepay/features/sites/viewmodel/site_detail_cubit.dart';
import 'package:sitepay/features/sites/viewmodel/site_form_cubit.dart';
import 'package:sitepay/features/sites/viewmodel/site_report_cubit.dart';
import 'package:sitepay/features/sites/viewmodel/site_report_document.dart';
import 'package:sitepay/features/sites/viewmodel/site_status_cubit.dart';

import '../../support/fakes.dart';
import '../../support/golden_support.dart';
import '../feature_support.dart';

Future<void> tick() => Future<void>.delayed(Duration.zero);

void main() {
  late SitePayRepository repo;
  setUp(() async => repo = await stRepo());

  group('SiteFormCubit', () {
    test('empty name / bad amount are rejected with the repository message and field', () {
      final c = SiteFormCubit(repo);
      expect(c.submit(), SiteSubmit.invalid);
      expect(c.state.error, isNotNull);
      expect(c.state.errorField, SiteField.name);
      c.setName('New site');
      c.setType('contract');
      expect(c.submit(), SiteSubmit.invalid);
      expect(c.state.errorField, SiteField.amount);
      c.setAmount('12abc');
      expect(c.submit(), SiteSubmit.invalid);
      expect(repo.state.sites.length, 3);
      c.close();
    });

    test('add normal and contract site; duplicate name rejected', () {
      final c = SiteFormCubit(repo);
      c.setName('Temple Road');
      c.setType('contract');
      c.setAmount('250000');
      c.setClientName('Mr Rao');
      c.setClientPhone('9876543210');
      c.setLocation('Kochi');
      expect(c.submit(), SiteSubmit.saved);
      final s = repo.state.sites.last;
      expect((s.name, s.type, s.contractAmount, s.clientName, s.location), ('Temple Road', 'contract', 250000, 'Mr Rao', 'Kochi'));
      expect(c.state.saved?.id, s.id);
      final d = SiteFormCubit(repo)..setName('temple road');
      expect(d.submit(), SiteSubmit.invalid);
      expect(d.state.error, isNotNull);
      c.close();
      d.close();
    });

    test('edit: flipping the materials setting on a site with expenses asks first', () {
      final site = repo.state.siteById('s1')!;
      final c = SiteFormCubit(repo, site: site);
      expect(c.isEdit, isTrue);
      expect(c.state.name, 'Villa Kochi');
      expect(c.state.materialIncluded, isTrue);
      c.setMaterialIncluded(false);
      expect(c.submit(), SiteSubmit.needsConfirm);
      expect(c.state.confirmExpenses, 1);
      expect(repo.state.siteById('s1')!.matIncluded, isTrue);
      expect(c.confirmBody(), contains('Villa Kochi'));
      expect(c.submit(confirmed: true), SiteSubmit.saved);
      expect(repo.state.siteById('s1')!.matIncluded, isFalse);
      c.close();
    });

    test('edit without changing the setting saves straight away', () {
      final c = SiteFormCubit(repo, site: repo.state.siteById('s2'));
      c.setLocation('Thrissur town');
      expect(c.submit(), SiteSubmit.saved);
      expect(repo.state.siteById('s2')!.location, 'Thrissur town');
      c.close();
    });
  });

  group('SiteStatusCubit', () {
    test('picking the current status keeps date/note, another starts fresh', () {
      repo.setSiteStatus('s1', const SiteStatusInput(status: 'onhold', date: '2026-12-10', reason: 'rain'));
      final c = SiteStatusCubit(repo, repo.state.siteById('s1')!);
      expect(c.state.selected, 'onhold');
      expect(c.state.date, '2026-12-10');
      c.pick('active');
      expect((c.state.date, c.state.reason), ('2026-12-20', ''));
      c.pick('onhold');
      expect((c.state.date, c.state.reason), ('2026-12-10', 'rain'));
      c.close();
    });

    test('no change -> noChange plan; cancelled is danger; completed has a closing summary', () {
      repo.setSiteStatus('s1', const SiteStatusInput(status: 'active', date: '2026-12-01'));
      final c = SiteStatusCubit(repo, repo.state.siteById('s1')!);
      expect(c.plan()!.noChange, isTrue);
      c.pick('cancelled');
      expect(c.plan()!.danger, isTrue);
      c.pick('completed');
      final p = c.plan()!;
      expect(p.closing!.balance, 75000);
      expect(p.closing!.profit, 11325);
      expect(p.label, 'Mark completed');
      c.setReason('  all done  ');
      c.setDate('2026-12-21');
      final p2 = c.plan()!;
      expect(p2.input.reason, 'all done');
      expect(c.commit(p2), isTrue);
      final s = repo.state.siteById('s1')!;
      expect((s.status, s.statusDate, s.statusReason), ('completed', '2026-12-21', 'all done'));
      c.close();
    });

    test('empty date -> error', () {
      final c = SiteStatusCubit(repo, repo.state.siteById('s1')!);
      c.pick('onhold');
      c.setDate('');
      expect(c.plan(), isNull);
      expect(c.state.error, 'Pick a date.');
      c.close();
    });
  });

  group('ReceiptFormCubit', () {
    test('contract site: kind contract shows the balance note; extra shows recover note', () {
      final c = ReceiptFormCubit(repo, siteId: 's1', lockSite: true);
      expect(c.state.siteId, 's1');
      expect(c.state.siteLocked, isTrue);
      expect(c.state.pendNote, contains('75,000'));
      expect(c.state.pendTone, 1);
      c.setKind('extra');
      expect(c.state.pendNote, isNotEmpty);
      c.close();
    });

    test('normal site has no contract amount note', () {
      final c = ReceiptFormCubit(repo, siteId: 's2');
      expect(c.state.pendNote, 'This site has no fixed contract amount.');
      expect(c.state.pendTone, 0);
      c.close();
    });

    test('validation: no site, bad amount; add updates the figures', () {
      final c = ReceiptFormCubit(repo);
      expect(c.save(), isFalse);
      expect(c.state.error, isNotNull);
      c.setSite('s1');
      c.setAmount('abc');
      expect(c.save(), isFalse);
      c.setAmount('2500');
      expect(c.save(), isTrue);
      expect(c.state.saved, isTrue);
      expect(repo.state.siteReceipts.where((r) => r.siteId == 's1').fold<double>(0, (a, r) => a + r.amount), 27500);
      c.close();
    });

    test('edit: loads the receipt and replaces it', () {
      final c = ReceiptFormCubit(repo, receiptId: 'r1');
      expect(c.state.siteId, 's1');
      expect(c.state.amount, '25000');
      c.setAmount('26000');
      expect(c.save(), isTrue);
      expect(repo.state.siteReceipts.firstWhere((r) => r.id == 'r1').amount, 26000);
      expect(repo.state.siteReceipts.length, 3);
      c.close();
    });
  });

  group('ExpenseFormCubit', () {
    test('billable default and hint follow category and site materials setting', () {
      final c = ExpenseFormCubit(repo, siteId: 's1');
      expect(c.state.billable, isFalse, reason: 'materials included -> our cost');
      expect(c.state.hint, contains('included in this site'));
      final d = ExpenseFormCubit(repo, siteId: 's3');
      expect(d.state.billable, isTrue);
      expect(d.state.hint, contains('Charge to client'));
      d.setBillable(false);
      expect(d.state.billable, isFalse);
      d.setSite('');
      expect(d.state.hasSite, isFalse);
      expect(d.state.hint, 'General expenses (no site) are always your cost.');
      c.close();
      d.close();
    });

    test('credit needs a supplier; cash expense adds; supplier suggestions', () {
      final c = ExpenseFormCubit(repo, siteId: 's1');
      expect(c.state.suppliers, contains('Sharma Traders'));
      c.setAmount('700');
      c.setPayMode('credit');
      expect(c.save(), isFalse);
      expect(c.state.error, isNotNull);
      c.setSupplier('Sharma Traders');
      expect(c.save(), isTrue);
      expect(repo.state.expenses.last.payMode, 'credit');
      expect(repo.state.expenses.last.amount, 700);
      c.close();
    });

    test('invalid amount rejected; edit keeps its id', () {
      final c = ExpenseFormCubit(repo, expenseId: 'x2');
      expect(c.state.siteId, 's2');
      c.setAmount('0');
      expect(c.save(), isFalse);
      c.setAmount('5500');
      expect(c.save(), isTrue);
      expect(repo.state.expenses.firstWhere((e) => e.id == 'x2').amount, 5500);
      c.close();
    });
  });

  group('SiteDetailCubit', () {
    test('Villa Kochi money, receipts, expenses and attendance summary', () {
      final c = SiteDetailCubit(repo, 's1');
      expect(c.state.money.received, 25000);
      expect(c.state.money.profit, 11325);
      expect(c.state.receipts.map((r) => r.id), ['r1']);
      expect(c.state.expenses.map((e) => e.id), ['x1']);
      expect(c.state.attendance.workers, greaterThan(0));
      expect(c.state.estimates, 0);
      c.close();
    });

    test('filters narrow expenses and clear; delete/toggle write through the repository', () async {
      final c = SiteDetailCubit(repo, 's2');
      c.toggleCategory('vehicle');
      expect(c.state.expenses, isEmpty);
      expect(c.state.allExpenses, 1);
      c.clearExpenseFilters();
      expect(c.state.expenses.length, 1);
      c.setPayBy('credit');
      expect(c.state.expenses, isEmpty);
      c.clearExpenseFilters();
      final before = repo.state.expenses.firstWhere((e) => e.id == 'x2').billable;
      c.toggleBillable('x2');
      await tick();
      expect(repo.state.expenses.firstWhere((e) => e.id == 'x2').billable, !before);
      expect(c.state.money.recover, isNot(5000));
      c.deleteExpense('x2');
      c.deleteReceipt('r2');
      await tick();
      expect(c.state.expenses, isEmpty);
      expect(c.state.receipts, isEmpty);
      expect(c.state.money.received, 0);
      c.close();
    });

    test('deleting the site marks the detail gone; missing site is gone', () async {
      final c = SiteDetailCubit(repo, 's2');
      c.deleteSite();
      await tick();
      expect(c.state.gone, isTrue);
      final m = SiteDetailCubit(repo, 'nope');
      expect(m.state.gone, isTrue);
      c.close();
      m.close();
    });

    test('reopen returns a completed site to active', () async {
      repo.setSiteStatus('s1', const SiteStatusInput(status: 'completed', date: '2026-12-10'));
      final c = SiteDetailCubit(repo, 's1');
      c.reopen();
      await tick();
      expect(c.state.site.status, 'active');
      c.close();
    });
  });

  group('SiteReportCubit', () {
    test('copy / WhatsApp send the web summary text; pdf hook', () async {
      final clip = FakeClipboard(), share = FakeShare();
      final c = SiteReportCubit(repo, 's1', clip, share);
      final doc = c.state.doc!;
      expect(doc.siteName, 'Villa Kochi');
      expect(doc.received, 25000);
      expect(doc.labour, 1675);
      expect(doc.expenses, 12000);
      expect(doc.profit, 11325);
      expect(doc.balance, 75000);
      await c.copy();
      expect(clip.last, buildSiteReportText(doc));
      expect(clip.last, contains('Villa Kochi'));
      await c.whatsApp();
      expect(share.sent.single, clip.last);
      SiteReportPdf.handler = null;
      await c.pdf();
      expect(c.state.notice!.text, 'PDF is not available yet');
      SiteReportDocument? got;
      SiteReportPdf.handler = (d) async {
        got = d;
        return true;
      };
      await c.pdf();
      expect(got!.siteId, 's1');
      SiteReportPdf.handler = (d) async => false;
      await c.pdf();
      expect(c.state.notice!.error, isTrue);
      SiteReportPdf.handler = null;
      await c.close();
    });

    test('period filter changes the figures; missing site is gone', () {
      final c = SiteReportCubit(repo, 's1', FakeClipboard(), FakeShare());
      c.setPeriod('today');
      expect(c.state.filters.period, 'today');
      expect(c.state.doc!.received, 0);
      final m = SiteReportCubit(repo, 'nope', FakeClipboard(), FakeShare());
      expect(m.state.gone, isTrue);
      c.close();
      m.close();
    });
  });

  for (final name in goldenNames()) {
    test('golden $name: site report document equals the web', () async {
      final g = loadGolden(name);
      final r = await goldenRepo(name);
      for (final a in ((g['ui'] as Map)['siteRep'] as List).cast<Map<String, dynamic>>()) {
        final f = filtersFrom((a['f'] as Map).cast<String, dynamic>());
        final c = SiteReportCubit(r, a['id'] as String, FakeClipboard(), FakeShare(), filters: f);
        final cap = (a['cap'] as Map<String, dynamic>)['g'] as Map<String, dynamic>;
        final d = c.state.doc!;
        final l = '$name ${a['id']}';
        near(d.received, cap['received'], '$l received');
        near(d.wages, cap['wages'], '$l wages');
        near(d.allowances, cap['allow'], '$l allow');
        near(d.ot, cap['ot'], '$l ot');
        near(d.labour, cap['staff'], '$l staff');
        near(d.expenses, cap['exp'], '$l exp');
        near(d.cost, cap['cost'], '$l cost');
        near(d.profit, cap['profit'], '$l profit');
        near(d.pending, cap['pending'], '$l pending');
        near(d.over, cap['over'], '$l over');
        if (cap['contract'] != null) near(d.contract!, cap['contract'], '$l contract');
        if (cap['balance'] != null) near(d.balance!, cap['balance'], '$l balance');
        for (final k in (cap['byCat'] as Map).keys) {
          near(d.byCategory[k] ?? 0, (cap['byCat'] as Map)[k], '$l cat $k');
        }
        final top = a['cap'] as Map<String, dynamic>;
        expect(d.receipts.map((x) => x.id).toList(), (top['receipts'] as List).cast<String>(), reason: '$l receipts');
        expect(d.expenseRows.map((x) => x.id).toList(), (top['exps'] as List).cast<String>(), reason: '$l exps');
        await c.close();
      }
    });
  }
}
