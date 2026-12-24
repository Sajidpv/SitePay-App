import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n_registry.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/domain/history.dart';
import 'package:sitepay/domain/inputs.dart';
import 'package:sitepay/domain/suppliers.dart';
import 'package:sitepay/domain/wages.dart';
import 'package:sitepay/features/pay/viewmodel/filter_cubit.dart';
import 'package:sitepay/features/pay/viewmodel/history_cubit.dart';
import 'package:sitepay/features/pay/viewmodel/pay_dialog_cubit.dart';
import 'package:sitepay/features/pay/viewmodel/pay_employee_cubit.dart';
import 'package:sitepay/features/pay/viewmodel/payments_bloc.dart';
import 'package:sitepay/features/pay/viewmodel/supplier_pay_cubit.dart';
import 'package:sitepay/features/pay/viewmodel/to_pay_cubit.dart';

import '../../support/golden_support.dart';
import 'pay_support.dart';

/// Derived Cubits follow their sources through streams: let them deliver.
Future<void> settle() => pumpEventQueue();

void main() {
  late SitePayRepository repo;

  setUp(() async {
    registerFeatureL10n();
    freezeWorld();
    repo = await repoFor(st: true);
  });
  tearDown(() => repo.dispose());

  group('FilterCubit', () {
    blocTest<FilterCubit, FilterState>(
      'period pills reset the custom range',
      build: () => FilterCubit(repo, 'pay', initial: const Filters(period: 'custom', from: '2026-12-01', to: '2026-12-05', status: 'unpaid')),
      act: (c) => c.setPeriod('lastmonth'),
      verify: (c) {
        expect(c.state.filters.period, 'lastmonth');
        expect(c.state.filters.from, '');
        expect(c.state.filters.to, '');
      },
    );

    test('defaults per screen: pay = this month unpaid, history = all time', () {
      expect(FilterCubit(repo, 'pay').state.filters.period, 'month');
      expect(FilterCubit(repo, 'pay').state.filters.status, 'unpaid');
      expect(FilterCubit(repo, 'phist').state.filters.period, 'all');
      expect(FilterCubit(repo, 'phist').state.periodActive, isFalse);
    });

    test('custom range is applied only when both dates are valid and in order', () {
      final c = FilterCubit(repo, 'phist');
      c.beginPeriodEdit();
      expect(c.state.draftTo, '2026-12-20');
      expect(c.state.draftFrom, '2026-12-14'); // today − 6 days like the web sheet
      expect(c.pickPeriod('custom'), isFalse); // sheet stays open
      expect(c.state.filters.period, 'custom');
      expect(c.state.filters.from, '2026-12-14');
      c.setDraftRange(to: '2026-12-01'); // "from" after "to"
      expect(c.state.draftBad, isTrue);
      expect(c.state.filters.to, '2026-12-20', reason: 'not applied yet');
      c.setDraftRange(from: '2026-11-20', to: '2026-12-10');
      expect(c.state.draftBad, isFalse);
      expect(c.state.filters.from, '2026-11-20');
      expect(c.state.filters.to, '2026-12-10');
      expect(c.pickPeriod('month'), isTrue); // quick periods close the sheet
      expect(c.state.filters.period, 'month');
    });

    blocTest<FilterCubit, FilterState>(
      'site / staff / supplier toggles, search and type',
      build: () => FilterCubit(repo, 'phist'),
      act: (c) {
        c.toggleSite('s1');
        c.toggleSite('none');
        c.toggleSite('s1');
        c.toggleStaff('e1');
        c.toggleSupplier('sharma traders');
        c.setQuery('sh');
        c.setType('sup');
      },
      expect: () => hasLength(7),
      verify: (c) {
        expect(c.state.filters.siteIds, ['none']);
        expect(c.state.filters.empIds, ['e1']);
        expect(c.state.filters.supKeys, ['sharma traders']);
        expect(c.state.filters.q, 'sh');
        expect(c.state.filters.type, 'sup');
        expect(c.state.anyActive, isTrue);
      },
    );

    test('select all, none and clear all', () {
      final c = FilterCubit(repo, 'phist');
      c.selectAllSites();
      expect(c.state.filters.siteIds, ['none', 's1', 's2', 's3']);
      c.clearSites();
      expect(c.state.filters.siteIds, isEmpty);
      c.selectAllSuppliers();
      expect(c.state.filters.supKeys.first, '', reason: '"No supplier" is part of select all');
      expect(c.state.filters.supKeys, contains('sharma traders'));
      c.selectAllStaff();
      expect(c.state.filters.empIds, ['e1', 'e2']);
      c.setQuery('x');
      c.clearAll();
      expect(c.state.filters, c.state.defaults);
      expect(c.state.anyActive, isFalse);
    });

    test('staff picker hides inactive staff unless ticked or "include inactive"', () {
      repo.setEmployeeActive('e2', false);
      final c = FilterCubit(repo, 'pay');
      expect(c.state.staffShown.map((e) => e.id), ['e1']);
      c.toggleIncludeInactive();
      expect(c.state.staffShown.map((e) => e.id), ['e1', 'e2']);
      c.toggleIncludeInactive();
      c.toggleStaff('e2');
      expect(c.state.staffShown.map((e) => e.id), ['e1', 'e2'], reason: 'a ticked person stays visible');
    });

    test('options follow the repository', () async {
      final c = FilterCubit(repo, 'pay');
      repo.addSite(const SiteInput(name: 'New site', type: 'normal'));
      await Future<void>.delayed(Duration.zero);
      expect(c.state.sites.map((e) => e.name), contains('New site'));
    });
  });

  group('ToPayCubit', () {
    ToPayCubit make({Filters? f}) => ToPayCubit(repo, FilterCubit(repo, 'pay', initial: f ?? const Filters(period: 'all', status: 'unpaid')));

    test('ST all time: wages 3,875, shops 16,000, both 19,875; Biju first', () {
      final c = make();
      final v = c.state.view;
      expect(v.grand, 3875);
      expect(v.supTotal, 16000);
      expect(v.both, 19875);
      expect(v.dueList.map((g) => g.emp.name), ['Biju', 'Raju']);
      expect(v.nDone, 0);
      expect(c.state.dates['sharma traders']!.oldest, '2026-12-12');
      expect(c.state.dates['sharma traders']!.last, '2026-12-12');
    });

    test('period / search / site / staff filters change the screen like the web', () async {
      final fc = FilterCubit(repo, 'pay', initial: const Filters(period: 'all', status: 'unpaid'));
      final c = ToPayCubit(repo, fc);
      fc.setPeriod('lastmonth');
      await settle();
      expect(c.state.view.dueList, isEmpty);
      expect(c.state.view.anyUnpaid, isTrue);
      expect(c.state.hasFilters, isFalse);
      expect(c.state.view.supTotal, 16000, reason: 'shop dues are all time');
      fc.setPeriod('all');
      fc.setQuery('rah');
      await settle();
      expect(c.state.view.dueList, isEmpty);
      expect(c.state.view.supDue, isEmpty, reason: 'the search also filters shops');
      expect(c.state.searching, isTrue);
      expect(c.state.shopsOwedAll, 1, reason: '"No shop matches your search." needs shops that were hidden');
      fc.setQuery('');
      fc.toggleSite('s2');
      await settle();
      expect(c.state.siteFilterOn, isTrue);
      expect(c.state.view.dueList.map((g) => g.emp.id), ['e2'], reason: 'only Biju worked at Shop Thrissur');
      expect(c.state.view.supTotal, 16000, reason: 'the site filter does not change shop dues');
      fc.clearAll();
      fc.setPeriod('all');
      fc.toggleStaff('e1');
      await settle();
      expect(c.state.view.supHidden, isTrue);
      expect(c.state.view.supTotal, 0);
      expect(c.state.view.both, isNull);
      expect(c.state.view.dueList.map((g) => g.emp.id), ['e1']);
    });

    test('sort: most due first vs name', () async {
      freezeWorld();
      final r = await repoFor();
      final a = r.addEmployee(const EmployeeInput(name: 'Anil', wage: '100')).value!;
      final z = r.addEmployee(const EmployeeInput(name: 'Zed', wage: '900')).value!;
      r.toggleAttendance(empId: a.id, date: '2026-12-19');
      r.toggleAttendance(empId: z.id, date: '2026-12-19');
      final c = ToPayCubit(r, FilterCubit(r, 'pay'));
      expect(c.state.view.dueList.map((g) => g.emp.name), ['Zed', 'Anil']);
      c.setSort('name');
      await settle();
      expect(c.state.view.dueList.map((g) => g.emp.name), ['Anil', 'Zed']);
      c.setSort('due');
      await settle();
      expect(c.state.view.dueList.map((g) => g.emp.name), ['Zed', 'Anil']);
      await r.dispose();
    });

    test('collapsible groups and breakdowns keep their state across data changes', () async {
      final c = make();
      expect(c.state.showDone, isFalse);
      c.toggleDone();
      c.toggleAdvance();
      c.toggleBreakdown('e1');
      expect(c.state.showDone && c.state.showAdvance, isTrue);
      expect(c.state.expanded, {'e1'});
      repo.addEmployee(const EmployeeInput(name: 'Another', wage: '500'));
      await settle();
      expect(c.state.showDone && c.state.showAdvance, isTrue, reason: 'a data change does not collapse');
      expect(c.state.expanded, {'e1'});
      c.toggleBreakdown('e1');
      expect(c.state.expanded, isEmpty);
    });

    test('targetFor: note, other unpaid days and site ids', () {
      final fc = FilterCubit(repo, 'pay', initial: const Filters(period: 'all', status: 'unpaid', siteIds: ['s2']));
      final c = ToPayCubit(repo, fc);
      final g = c.state.view.dueList.single; // Biju: 1 of his 3 unpaid days is at Shop Thrissur
      final t = c.targetFor(g, partial: true);
      expect(t.partial, isTrue);
      expect(t.siteIds, ['s2']);
      expect(t.other, 2);
      expect(t.note, contains('Shop Thrissur'));
      expect(t.note, contains('Unpaid only'));
    });

    test('updates when payments are recorded', () async {
      final c = make();
      final g = c.state.view.dueList.last; // Raju 1,600
      repo.markPaid(g, 1600);
      await settle();
      expect(c.state.view.grand, 2275);
      expect(c.state.view.doneList, isEmpty);
      expect(c.state.view.paidBy['e1'], 1600);
      expect(c.state.view.paidOnly.map((x) => x.emp.id), ['e1']);
      expect(c.state.view.nDone, 1);
    });
  });

  group('PayDialogCubit', () {
    PayTarget target(PayGroup g, {bool partial = false}) => PayTarget(group: g, note: 'n', other: 0, siteIds: const [], partial: partial);

    test('full by default; Full chip, Partial chip, amount validation', () async {
      final (r, id) = await oneDay(1100);
      final c = PayDialogCubit(target(groupOf(r, id)));
      expect(c.state.amount, '1100');
      expect(c.state.isFull, isTrue);
      expect(c.state.left, 0);
      c.setAmount('600');
      expect(c.state.isFull, isFalse);
      expect(c.state.left, 500);
      c.setAmount('1,500');
      expect(c.state.left, -400);
      c.partial();
      expect(c.state.amount, '');
      expect(c.state.ok, isFalse);
      expect(c.prepare(), isNull);
      expect(c.state.error, 'Enter an amount more than 0 (up to 1,000,000,000).');
      c.setAmount('12abc');
      expect(c.state.error, isNull, reason: 'typing clears the error');
      expect(c.prepare(), isNull);
      c.full();
      expect(c.state.amount, '1100');
      expect(c.prepare()!.rest, 0);
      await r.dispose();
    });

    test('"Pay part…" opens empty; partial / extra confirmations', () async {
      final (r, id) = await oneDay(1100);
      final c = PayDialogCubit(target(groupOf(r, id), partial: true));
      expect(c.state.amount, '');
      c.setAmount('600');
      expect(c.prepare(), const PayConfirm(paid: 600, rest: 500));
      c.setAmount('1500');
      expect(c.prepare(), const PayConfirm(paid: 1500, rest: -400));
      c.setAmount('0');
      expect(c.prepare(), isNull);
      await r.dispose();
    });

    test('nothing due but unpaid days: 0 is allowed ("Mark paid")', () async {
      final (r, id) = await oneDay(1100);
      r.markPaid(groupOf(r, id), 1500); // advance 400
      r.toggleAttendance(empId: id, date: '2026-12-18'); // a new 1,100 day -> due 700
      final g = groupOf(r, id);
      expect(g.due, 700);
      // a day worth less than the advance: due <= 0
      final (r2, id2) = await oneDay(300);
      r2.markPaid(groupOf(r2, id2), 1000); // advance 700
      r2.toggleAttendance(empId: id2, date: '2026-12-18');
      final g2 = groupOf(r2, id2);
      expect(g2.toPay, 0);
      final c = PayDialogCubit(PayTarget(group: g2, note: '', other: 0, siteIds: const []));
      expect(c.state.amount, '0');
      expect(c.state.ok, isTrue);
      expect(c.prepare()!.rest, -400, reason: 'due = 300 − 700 advance = −400; paying 0 keeps it');
      await r.dispose();
      await r2.dispose();
    });
  });

  group('PaymentsBloc – wages', () {
    blocTest<PaymentsBloc, PaymentsState>(
      '600 on 1,100 leaves 500 to pay (carry)',
      setUp: () async {
        repo = (await oneDay(1100)).$1;
      },
      build: () => PaymentsBloc(repo),
      act: (b) => b.add(WagePayRequested(groupOf(repo, repo.state.employees.single.id), 600, note: 'f')),
      expect: () => [isA<PaymentsState>().having((s) => s.ok, 'ok', true).having((s) => s.kind, 'kind', PaymentsKind.wagePaid)],
      verify: (_) {
        final id = repo.state.employees.single.id;
        final p = repo.state.payouts.single;
        expect((p.total, p.due, p.amount, p.carry), (1100.0, 1100.0, 600.0, 500.0));
        expect(p.filterNote, 'f');
        expect(balanceMap(repo.state)[id], 500);
        expect(wagesDue(repo.state)[id], 500);
        // the To-pay screen now lists Raju with the 500 balance (no unpaid days)
        final v = ToPayCubit(repo, FilterCubit(repo, 'pay', initial: const Filters(period: 'all', status: 'unpaid'))).state.view;
        expect(v.dueList.single.due, 500);
        expect(v.dueList.single.bal, 500);
        expect(v.dueList.single.recs, isEmpty);
      },
    );

    blocTest<PaymentsBloc, PaymentsState>(
      'extra 1,500 on 1,100 becomes an advance (−400)',
      setUp: () async {
        repo = (await oneDay(1100)).$1;
      },
      build: () => PaymentsBloc(repo),
      act: (b) => b.add(WagePayRequested(groupOf(repo, repo.state.employees.single.id), 1500)),
      verify: (_) {
        final id = repo.state.employees.single.id;
        expect(repo.state.payouts.single.carry, -400);
        expect(balanceMap(repo.state)[id], -400);
        expect(wagesDue(repo.state)[id] ?? 0, 0);
        final v = ToPayCubit(repo, FilterCubit(repo, 'pay', initial: const Filters(period: 'all', status: 'unpaid'))).state.view;
        expect(v.advTotal, 400);
        expect(v.advN, 1);
        expect(v.dueList, isEmpty);
      },
    );

    blocTest<PaymentsBloc, PaymentsState>(
      'invalid amount fails with the web message and records nothing',
      setUp: () async {
        repo = (await oneDay(1100)).$1;
      },
      build: () => PaymentsBloc(repo),
      act: (b) => b.add(WagePayRequested(groupOf(repo, repo.state.employees.single.id), 0)),
      expect: () => [isA<PaymentsState>().having((s) => s.error, 'error', 'Enter an amount more than 0 (up to 1,000,000,000).')],
      verify: (_) => expect(repo.state.payouts, isEmpty),
    );

    blocTest<PaymentsBloc, PaymentsState>(
      'Undo reverts days and balance',
      setUp: () async {
        repo = (await oneDay(1100)).$1;
        repo.markPaid(groupOf(repo, repo.state.employees.single.id), 600);
      },
      build: () => PaymentsBloc(repo),
      act: (b) => b.add(PayoutUndoRequested(repo.state.payouts.single.id)),
      expect: () => [isA<PaymentsState>().having((s) => s.kind, 'kind', PaymentsKind.undone)],
      verify: (_) {
        final id = repo.state.employees.single.id;
        expect(repo.state.payouts, isEmpty);
        expect(repo.state.attendance.single.isPaid, isFalse);
        expect(balanceMap(repo.state)[id] ?? 0, 0);
        expect(wagesDue(repo.state)[id], 1100);
      },
    );

    test('snapshot at pay time: rate changes afterwards do not change the paid day', () async {
      final (r, id) = await oneDay(1100);
      final b = PaymentsBloc(r);
      b.add(WagePayRequested(groupOf(r, id), 1100));
      await b.stream.first;
      r.editEmployee(id, const EmployeeInput(name: 'Raju', wage: '2000'));
      final rec = r.state.attendance.single;
      expect(rec.wage, 1100, reason: 'wage frozen when paid');
      await b.close();
      await r.dispose();
    });
  });

  group('PaymentsBloc – suppliers', () {
    Future<PaymentsState> send(PaymentsBloc b, PaymentsEvent e) async {
      b.add(e);
      return b.stream.first;
    }

    test('partial payment keeps the rest due; exact settles; extra becomes advance', () async {
      final b = PaymentsBloc(repo);
      expect(supplierLedger(repo.state).firstWhere((x) => x.key == 'sharma traders').still, 16000);
      var s = await send(b, const SupplierPayRequested(SupplierPaymentInput(supplier: 'sharma traders', amount: '6000', date: '2026-12-20')));
      expect(s.ok, isTrue);
      var row = supplierLedger(repo.state).firstWhere((x) => x.key == 'sharma traders');
      expect((row.still, row.advance, row.paid), (10000, 0, 11000));
      expect(row.name, 'Sharma Traders', reason: 'the ledger spelling is kept');
      s = await send(b, const SupplierPayRequested(SupplierPaymentInput(supplier: 'Sharma Traders', amount: '10,000', date: '2026-12-20', note: ' last ')));
      row = supplierLedger(repo.state).firstWhere((x) => x.key == 'sharma traders');
      expect((row.still, row.advance), (0, 0));
      expect(repo.state.supplierPayments.last.note, 'last');
      s = await send(b, const SupplierPayRequested(SupplierPaymentInput(supplier: 'Sharma Traders', amount: '1500', date: '2026-12-21')));
      row = supplierLedger(repo.state).firstWhere((x) => x.key == 'sharma traders');
      expect((row.still, row.advance), (0, 1500), reason: 'extra is an advance');
      await b.close();
    });

    test('a brand new supplier can be paid in advance; validation messages', () async {
      final b = PaymentsBloc(repo);
      var s = await send(b, const SupplierPayRequested(SupplierPaymentInput(supplier: '  ', amount: '10', date: '2026-12-20')));
      expect(s.error, 'Enter the shop / supplier name.');
      s = await send(b, const SupplierPayRequested(SupplierPaymentInput(supplier: 'X', amount: '0', date: '2026-12-20')));
      expect(s.error, 'Enter an amount greater than 0.');
      s = await send(b, const SupplierPayRequested(SupplierPaymentInput(supplier: 'X', amount: '5', date: '')));
      expect(s.error, 'Pick a date.');
      s = await send(b, const SupplierPayRequested(SupplierPaymentInput(supplier: 'Fresh Cement', amount: '2500', date: '2026-12-20')));
      expect(s.ok, isTrue);
      final row = supplierLedger(repo.state).firstWhere((x) => x.key == 'fresh cement');
      expect((row.advance, row.still), (2500, 0));
      await b.close();
    });

    test('edit and delete a payment', () async {
      final b = PaymentsBloc(repo);
      var s = await send(b, const SupplierPayRequested(SupplierPaymentInput(supplier: 'Sharma Traders', amount: '4000', date: '2026-12-15', note: 'x'), editId: 'p1'));
      expect(s.kind, PaymentsKind.supplierEdited);
      expect(repo.state.supplierPayments.single.amount, 4000);
      s = await send(b, const SupplierPayRequested(SupplierPaymentInput(supplier: 'Sharma Traders', amount: '1', date: '2026-12-15'), editId: 'nope'));
      expect(s.error, 'Payment not found.');
      s = await send(b, const SupplierPaymentDeleteRequested('p1'));
      expect(s.kind, PaymentsKind.supplierDeleted);
      expect(repo.state.supplierPayments, isEmpty);
      expect(supplierLedger(repo.state).firstWhere((x) => x.key == 'sharma traders').still, 21000);
      await b.close();
    });
  });

  group('SupplierPayCubit', () {
    test('link with a supplier: fixed name, amount pre-filled with the due', () {
      final c = SupplierPayCubit(repo, supplier: 'Sharma Traders');
      expect(c.state.fixed, isTrue);
      expect(c.state.amount, '16000');
      expect(c.state.owed, 16000);
      expect(c.state.showSummary, isTrue);
      expect(c.state.date, '2026-12-20');
    });

    test('picker: existing supplier pre-fills; "Nothing due" for settled; new supplier clears', () {
      final c = SupplierPayCubit(repo);
      expect(c.state.fixed, isFalse);
      expect(c.state.showSummary, isFalse);
      c.pick('sharma traders');
      expect(c.state.name, 'Sharma Traders');
      expect(c.state.amount, '16000');
      c.pick('nair hardware'); // cash purchases only
      expect(c.state.amount, '');
      expect(c.state.owed, 0);
      expect(c.state.showSummary, isTrue);
      c.pick(newSupplierValue);
      expect(c.state.name, '');
      expect(c.state.showSummary, isFalse);
      c.setName('  Brand New  ');
      expect(c.state.shown, 'Brand New');
      expect(c.state.showSummary, isTrue);
    });

    test('live line: still due after / extra kept as advance / settles', () {
      final c = SupplierPayCubit(repo, supplier: 'Sharma Traders');
      c.setAmount('6000');
      expect((c.state.liveOk, c.state.liveLeft), (true, 10000));
      c.setAmount('16000');
      expect(c.state.liveLeft, 0);
      c.setAmount('17000');
      expect(c.state.liveLeft, -1000);
      c.setAmount('abc');
      expect(c.state.liveOk, isFalse);
    });

    test('prepare: errors, then the confirmation figures (over = advance)', () {
      final c = SupplierPayCubit(repo);
      expect(c.prepare(), isNull);
      expect(c.state.error, 'Enter the shop / supplier name.');
      c.pick('sharma traders');
      c.setAmount('0');
      expect(c.prepare(), isNull);
      expect(c.state.error, 'Enter an amount greater than 0.');
      c.setAmount('17000');
      c.setDate('');
      expect(c.prepare(), isNull);
      expect(c.state.error, 'Pick a date.');
      c.setDate('2026-12-20');
      final p = c.prepare()!;
      expect((p.amount, p.over, p.stillAfter, p.shown, p.editing), (17000, 1000, 0, 'Sharma Traders', false));
      c.setAmount('6000');
      final q = c.prepare()!;
      expect((q.over, q.stillAfter), (-10000, 10000));
    });

    test('editing counts the edited payment as unpaid', () {
      final c = SupplierPayCubit(repo, paymentId: 'p1');
      expect(c.state.fixed, isTrue);
      expect(c.state.editing!.id, 'p1');
      expect(c.state.amount, '5000');
      expect(c.state.owed, 21000, reason: '16,000 now + the 5,000 being edited');
      expect(c.prepare()!.editing, isTrue);
    });
  });

  group('PayEmployeeCubit', () {
    test('no pick: Next unavailable; pick shows due; inactive staff can be paid', () {
      repo.setEmployeeActive('e2', false);
      final c = PayEmployeeCubit(repo);
      expect(c.state.selected, isFalse);
      expect(c.state.employees.map((e) => e.name), ['Raju', 'Biju'], reason: 'active first');
      c.next();
      expect(c.state.step, PayEmployeeStep.pick);
      c.select('e2');
      expect(c.state.selected, isTrue);
      expect(c.state.owed, 2275);
      expect(c.state.advance, 0);
      expect(c.state.group!.recs, hasLength(3));
      c.next();
      expect(c.state.step, PayEmployeeStep.pay);
      expect(c.target!.note, 'All unpaid days');
      expect(c.target!.other, 0);
      c.back();
      expect(c.state.step, PayEmployeeStep.pick);
    });

    test('nothing due + advance; preselected by link', () async {
      final (r, id) = await oneDay(1100);
      r.markPaid(groupOf(r, id), 1500);
      final c = PayEmployeeCubit(r, initialId: id);
      expect(c.state.selectedId, id);
      expect(c.state.owed, 0);
      expect(c.state.advance, 400);
      expect(PayEmployeeCubit(r, initialId: 'ghost').state.selected, isFalse);
      await r.dispose();
    });
  });

  group('HistoryCubit', () {
    HistoryCubit make(Filters f) => HistoryCubit(repo, FilterCubit(repo, 'phist', initial: f));

    test('ST: 4 rows, newest first, totals', () {
      final c = make(const Filters());
      expect(c.state.result.rows.map((x) => x.id), ['sp1', 'rr2', 'rr3', 'rr1']);
      expect((c.state.result.wages, c.state.result.sups, c.state.result.recv, c.state.result.net), (0, 5000, 59000, 54000));
      expect(c.state.total, 4);
      expect(c.state.months.single.key, '2026-12');
    });

    test('type pills + staff / supplier / site filters hide types that do not apply', () async {
      final fc = FilterCubit(repo, 'phist');
      final c = HistoryCubit(repo, fc);
      fc.setType('recv');
      await settle();
      expect(c.state.result.rows.every((x) => x.kind == HistKind.recv), isTrue);
      expect(c.state.result.rows, hasLength(3));
      fc.setType('all');
      fc.toggleStaff('e1');
      await settle();
      expect(c.state.narrowed, isTrue);
      expect(c.state.result.rows, isEmpty, reason: 'a staff filter hides suppliers and receipts');
      fc.clearStaff();
      fc.toggleSupplier('sharma traders');
      await settle();
      expect(c.state.result.rows.map((x) => x.id), ['sp1']);
      fc.clearSuppliers();
      fc.toggleSite('s1');
      await settle();
      expect(c.state.result.rows.map((x) => x.id), ['rr1'], reason: 'site filter hides supplier payments');
      fc.clearAll();
      fc.setQuery('thrissur');
      await settle();
      expect(c.state.result.rows.map((x) => x.id), ['rr2']);
      fc.setQuery('₹5,');
      await settle();
      expect(c.state.result.rows.map((x) => x.id), ['sp1']);
    });

    test('period incl. custom range', () async {
      final fc = FilterCubit(repo, 'phist');
      final c = HistoryCubit(repo, fc);
      fc.setPeriod('lastmonth');
      await settle();
      expect(c.state.result.rows, isEmpty);
      fc.beginPeriodEdit();
      fc.pickPeriod('custom');
      fc.setDraftRange(from: '2026-12-11', to: '2026-12-12');
      await settle();
      expect(c.state.result.rows.map((x) => x.id), ['rr2', 'rr3']);
      expect(c.state.result.recv, 34000);
    });

    test('paging: 40 at a time, filter change resets', () async {
      freezeWorld();
      final r = await repoFor();
      for (var i = 0; i < 95; i++) {
        r.addReceipt(ReceiptInput(siteId: r.addSite(SiteInput(name: 'S$i', type: 'normal')).value!.id, amount: '${i + 1}', date: '2026-12-1${i % 9}'));
      }
      final fc = FilterCubit(r, 'phist');
      final c = HistoryCubit(r, fc);
      expect(c.state.limit, 40);
      expect(c.state.months.expand((m) => m.rows), hasLength(40));
      expect(c.state.hasMore, isTrue);
      c.showMore();
      c.showMore();
      expect(c.state.months.expand((m) => m.rows), hasLength(95));
      expect(c.state.hasMore, isFalse);
      fc.setQuery('S1');
      await settle();
      expect(c.state.limit, 40);
      await r.dispose();
    });

    test('report screen state: open, close, By type / By date; data uses the filters', () async {
      final fc = FilterCubit(repo, 'phist');
      final c = HistoryCubit(repo, fc);
      expect(c.state.reportOpen, isFalse);
      fc.setType('recv');
      await settle();
      c.openReport();
      c.setReportBy('date');
      final d = c.reportData();
      expect(c.state.reportOpen, isTrue);
      expect(d.by, 'date');
      expect(d.rows, hasLength(3));
      expect(d.filterText, 'Type: Received · All sites · All staff · All time');
      expect(d.periodText, 'All dates');
      expect(d.kinds, [HistKind.recv]);
      expect(d.byDate.map((g) => g.date), ['2026-12-12', '2026-12-11', '2026-12-10']);
      c.closeReport();
      expect(c.state.reportOpen, isFalse);
    });

    test('a new payment appears at the top', () async {
      final c = make(const Filters());
      repo.addSupplierPayment(const SupplierPaymentInput(supplier: 'Sharma Traders', amount: '100', date: '2026-12-20'));
      await settle();
      expect(c.state.result.rows.first.kind, HistKind.sup);
      expect(c.state.result.rows.first.date, '2026-12-20');
      expect(c.state.total, 5);
    });
  });
}
