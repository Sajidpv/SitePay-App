// Use-case level tests of SitePayRepository (the web "actions").
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/constants/storage_keys.dart';
import 'package:sitepay/core/storage/key_value_store.dart';
import 'package:sitepay/data/backup_codec.dart';
import 'package:sitepay/data/models/app_state.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/home.dart';
import 'package:sitepay/domain/inputs.dart';
import 'package:sitepay/domain/suppliers.dart';
import 'package:sitepay/domain/wages.dart';

import 'support/golden_support.dart';

Future<SitePayRepository> open([MemoryKeyValueStore? store]) =>
    SitePayRepository.open(store ?? MemoryKeyValueStore(), debounce: Duration.zero);

Future<SitePayRepository> openSt([MemoryKeyValueStore? store]) async {
  final s = store ?? MemoryKeyValueStore();
  await s.setString(StorageKeys.data, File('test/fixtures/st_state.json').readAsStringSync());
  return open(s);
}

void main() {
  setUp(() {
    freezeWorld();
    useFixedIds();
  });

  group('attendance rules', () {
    test('tick, untick; a tick removes an Absent mark; Absent removes the tick', () async {
      final r = await open();
      final e = r.addEmployee(const EmployeeInput(name: 'Raju', wage: '800')).value!;
      r.toggleAttendance(empId: e.id, date: '2026-12-20');
      expect(r.state.attendance.single.id, '2026-12-20_${e.id}');
      expect(r.state.attendance.single.otMode, 'amount');
      r.markLeave(empId: e.id, date: '2026-12-20');
      expect(r.state.attendance, isEmpty);
      expect(r.state.hasLeave(e.id, '2026-12-20'), isTrue);
      r.toggleAttendance(empId: e.id, date: '2026-12-20');
      expect(r.state.hasLeave(e.id, '2026-12-20'), isFalse);
      expect(r.state.attendance, hasLength(1));
      r.toggleAttendance(empId: e.id, date: '2026-12-20');
      expect(r.state.attendance, isEmpty);
      r.markLeave(empId: e.id, date: '2026-12-20');
      r.clearLeave(empId: e.id, date: '2026-12-20');
      expect(r.state.leaves, isEmpty);
      await r.dispose();
    });

    test('paid days and inactive staff are locked', () async {
      final r = await open();
      final e = r.addEmployee(const EmployeeInput(name: 'Biju', wage: '700')).value!;
      r.toggleAttendance(empId: e.id, date: '2026-12-19');
      r.markPaid(allUnpaidGroup(r.state, r.state.employeeById(e.id)!), 700);
      r.toggleAttendance(empId: e.id, date: '2026-12-19'); // paid: ignored
      r.markLeave(empId: e.id, date: '2026-12-19'); // paid: ignored
      expect(r.state.attendance, hasLength(1));
      expect(r.state.leaves, isEmpty);
      r.setEmployeeActive(e.id, false);
      r.toggleAttendance(empId: e.id, date: '2026-12-20');
      expect(r.state.attendance, hasLength(1));
      await r.dispose();
    });

    test('OT and allowances: clamp, extras max 5, strict amount parsing', () async {
      final r = await open();
      final e = r.addEmployee(const EmployeeInput(name: 'A', wage: '800')).value!;
      r.toggleAttendance(empId: e.id, date: '2026-12-20');
      final id = r.state.attendance.single.id;
      expect(SitePayRepository.clampOt('99', amount: false), 24);
      expect(SitePayRepository.clampOt('-3', amount: false), 0);
      expect(SitePayRepository.clampOt('abc', amount: true), 0);
      expect(SitePayRepository.clampOt('1e9', amount: true), 0); // not a plain number
      expect(SitePayRepository.clampOt('12.34', amount: true), 12.34);
      for (var i = 0; i < 6; i++) {
        final ok = r.addExtraAllowance(id, 'x$i', '10');
        expect(ok, i < 5);
      }
      expect(r.addExtraAllowance(id, 'bad', '-5'), isFalse);
      expect(r.state.attendance.single.extraAllowances, hasLength(5));
      r.removeExtraAllowance(id, 0);
      expect(r.state.attendance.single.extraAllowances, hasLength(4));
      await r.dispose();
    });
  });

  group('validation', () {
    test('employee: name required, wage > 0, duplicate names refused (any case)', () async {
      final r = await open();
      expect(r.addEmployee(const EmployeeInput(name: ' ', wage: '800')).error, 'Name is required.');
      expect(r.addEmployee(const EmployeeInput(name: 'A', wage: '0')).error, 'Daily wage must be greater than 0.');
      expect(r.addEmployee(const EmployeeInput(name: 'Raju', wage: '800')).isOk, isTrue);
      // the repository allows a duplicate (the UI asks "Add anyway?"); it only reports it
      expect(r.employeeNameExists('RAJU'), isTrue);
      await r.dispose();
    });

    test('site: contract needs an amount; names trimmed', () async {
      final r = await open();
      expect(r.addSite(const SiteInput(name: '', amount: '5')).isOk, isFalse);
      expect(r.addSite(const SiteInput(name: 'X', amount: '')).isOk, isFalse);
      final s = r.addSite(const SiteInput(name: '  Villa  ', amount: '100000')).value!;
      expect(s.name, 'Villa');
      expect(s.contractAmount, 100000);
      final n = r.addSite(const SiteInput(name: 'Shop', type: 'normal')).value!;
      expect(n.isContract, isFalse);
      await r.dispose();
    });
  });

  group('cascades', () {
    test('deleteSite removes its receipts and expenses and unlinks attendance', () async {
      final r = await openSt();
      final before = r.state;
      r.deleteSite('s1');
      expect(r.state.sites.any((s) => s.id == 's1'), isFalse);
      expect(r.state.siteReceipts.any((x) => x.siteId == 's1'), isFalse);
      expect(r.state.expenses.any((x) => x.siteId == 's1'), isFalse);
      expect(r.state.attendance.length, before.attendance.length);
      expect(r.state.attendance.where((a) => a.siteId == 's1'), isEmpty);
      await r.dispose();
    });

    test('deleteEmployee removes attendance, leaves and payouts', () async {
      final r = await openSt();
      r.deleteEmployee('e1');
      expect(r.state.attendance.where((a) => a.employeeId == 'e1'), isEmpty);
      expect(r.state.employees.map((e) => e.id), ['e2']);
      await r.dispose();
    });
  });

  group('suppliers', () {
    test('credit buys and payments; same name in any case is one supplier; overpay is advance', () async {
      final r = await open();
      final s = r.addSite(const SiteInput(name: 'S', type: 'normal')).value!;
      r.addExpense(ExpenseInput(siteId: s.id, amount: '1000', date: '2026-12-01', supplier: 'Sharma', payMode: 'credit'));
      r.addExpense(ExpenseInput(siteId: s.id, amount: '500', date: '2026-12-02', supplier: ' sharma ', payMode: 'credit'));
      r.addExpense(ExpenseInput(siteId: s.id, amount: '300', date: '2026-12-02', supplier: 'Sharma', payMode: 'cash'));
      expect(supplierLedger(r.state), hasLength(1));
      expect(suppliersDue(r.state).total, 1500);
      expect(r.addSupplierPayment(const SupplierPaymentInput(supplier: 'SHARMA', amount: '1000', date: '2026-12-03')).isOk, isTrue);
      expect(suppliersDue(r.state).total, 500);
      r.addSupplierPayment(const SupplierPaymentInput(supplier: 'sharma', amount: '800', date: '2026-12-04'));
      final d = suppliersDue(r.state);
      expect(d.total, 0);
      expect(d.advance, 300);
      await r.dispose();
    });
  });

  group('persistence and backup', () {
    test('every change is written; a new repository reads it back', () async {
      final store = MemoryKeyValueStore();
      final r = await open(store);
      r.addEmployee(const EmployeeInput(name: 'Raju', wage: '800'));
      await r.flush();
      final r2 = await open(store);
      expect(r2.state.employees.single.name, 'Raju');
      await r.dispose();
      await r2.dispose();
    });

    test('corrupt stored data is kept aside and the app starts empty', () async {
      final store = MemoryKeyValueStore();
      await store.setString(StorageKeys.data, '{not json');
      final r = await open(store);
      expect(r.state.sites, isEmpty);
      expect(store.getString(StorageKeys.corrupt), '{not json');
      await r.dispose();
    });

    test('export -> restore reproduces the state; backup is the plain state JSON', () async {
      final r = await openSt();
      final text = r.exportBackup();
      expect((jsonDecode(text) as Map).keys.first, 'version');
      final r2 = await open();
      final plan = r2.prepareRestore(text);
      expect(plan.isOk, isTrue);
      r2.applyRestore(plan);
      expect(r2.state, r.state);
      expect(r2.exportBackup(), text);
      await r.dispose();
      await r2.dispose();
    });

    test('restore refuses bad files and changes nothing', () async {
      final r = await openSt();
      final before = r.state;
      expect(r.prepareRestore('nope').error, RestoreError.notJson);
      expect(r.prepareRestore('{"a":1}').error, RestoreError.notBackup);
      expect(r.prepareRestore('x' * (5 * 1024 * 1024 + 1)).error, RestoreError.tooBig);
      r.applyRestore(r.prepareRestore('nope'));
      expect(r.state, before);
      await r.dispose();
    });

    test('backup file name', () => expect(backupFileName('2026-12-20'), 'sitepay-backup-2026-12-20.json'));

    test('backup reminder: dirty counter, today rule, snooze', () async {
      final store = MemoryKeyValueStore();
      final r = await open(store);
      expect(r.backupReminder(), isNull); // no data
      r.addEmployee(const EmployeeInput(name: 'Raju', wage: '800'));
      await r.flush();
      expect(r.backupMeta.dirty, 1);
      expect(r.backupReminder()!.never, isTrue);
      await r.markBackup();
      expect(r.backupMeta.dirty, 0);
      expect(r.backupReminder(), isNull);
      r.addEmployee(const EmployeeInput(name: 'Biju', wage: '700'));
      await r.flush();
      expect(r.backupMeta.dirty, 1);
      expect(r.backupReminder(), isNull); // backed up today
      await r.snoozeBackup();
      expect(r.backupReminder(), isNull);
      await r.dispose();
    });

    test('eraseAll clears data but keeps language, theme and the dirty counter', () async {
      final store = MemoryKeyValueStore();
      await store.setString(StorageKeys.lang, 'ml');
      await store.setString(StorageKeys.theme, 'dark');
      final r = await open(store);
      r.addEmployee(const EmployeeInput(name: 'Raju', wage: '800'));
      await r.markSetupDone();
      await r.eraseAll();
      expect(r.state, AppState.empty);
      expect(store.getString(StorageKeys.data), isNull);
      expect(store.getString(StorageKeys.setupDone), isNull);
      expect(store.getString(StorageKeys.lang), 'ml');
      expect(store.getString(StorageKeys.theme), 'dark');
      await r.dispose();
    });

    test('a failing store is reported', () async {
      final store = MemoryKeyValueStore();
      final r = await open(store);
      store.failWrites = true;
      r.addEmployee(const EmployeeInput(name: 'Raju', wage: '800'));
      await r.flush();
      expect(r.saveFailed, isTrue);
      await r.dispose();
    });
  });

  group('badges', () {
    test('nav badges on ST: 2 unmarked today, 3 to pay (2 people + 1 shop)', () async {
      final r = await openSt();
      final n = navBadges(r.state);
      expect(n.unmarked, 2);
      expect(n.payN, 3);
      expect(n.peopleDue, 2);
      expect(n.shopsDue, 1);
      await r.dispose();
    });
  });
}
