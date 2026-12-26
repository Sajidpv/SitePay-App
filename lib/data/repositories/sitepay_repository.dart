/// The single source of truth for app data.
///
/// * Holds the persisted [AppState] and exposes it as a broadcast
///   `Stream<AppState>` ([stream]) plus the synchronous [state].
/// * Every mutation is a use-case method: it validates (web rules), sanitises
///   the values it stores, updates the state, persists it (debounced, one
///   atomic string write to `sitepay_v1`), counts the change for the backup
///   reminder (`sitepay_dirty`).
/// * Blocs subscribe to [stream]; views never touch storage directly.
library;

import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';

import '../../core/constants/limits.dart';
import '../../core/constants/storage_keys.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/ids.dart';
import '../../core/utils/js_compat.dart';
import '../../core/utils/number_format.dart';
import '../../core/utils/result.dart';
import '../../domain/estimates.dart';
import '../../domain/figures.dart';
import '../../domain/inputs.dart';
import '../../domain/suppliers.dart';
import '../../domain/wages.dart';
import '../backup_codec.dart';
import '../local_data_source.dart';
import '../models/app_state.dart';
import '../models/business_details.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../models/estimate.dart';
import '../models/money.dart';
import '../models/site.dart';
import '../../core/storage/key_value_store.dart';

/// Backup bookkeeping (web `sitepay_dirty`, `sitepay_lastbackup`, `sitepay_backup_snooze`).
class BackupMeta {
  const BackupMeta({required this.dirty, required this.lastBackup, required this.snoozeUntil});
  final int dirty;

  /// `YYYY-MM-DD` of the last backup, '' = never.
  final String lastBackup;

  /// epoch ms until which the reminder is hidden.
  final int snoozeUntil;
}

/// What the "back up now" banner should say, or null = hidden.
class BackupReminder {
  const BackupReminder({required this.never, required this.night});

  /// Never backed up.
  final bool never;

  /// After 9 pm: stronger wording.
  final bool night;
}

class SitePayRepository {
  SitePayRepository._(this._ds, AppState initial, this.loadInfo, this._debounce) : _state = initial {
    _lastBackup = _ds.getStr(StorageKeys.lastBackup);
    _dirty = _ds.getInt(StorageKeys.dirty);
  }

  /// Loads (and sanitises) the stored data. [debounce] = persistence delay
  /// (`Duration.zero` writes immediately).
  static Future<SitePayRepository> open(
    KeyValueStore store, {
    Duration debounce = const Duration(milliseconds: 150),
  }) async {
    final ds = LocalDataSource(store);
    final r = ds.load();
    return SitePayRepository._(ds, r.state, r, debounce);
  }

  final LocalDataSource _ds;
  final Duration _debounce;

  /// How the initial load went (corrupt data, dropped rows).
  final LoadResult loadInfo;

  AppState _state;
  final StreamController<AppState> _changes = StreamController<AppState>.broadcast();
  final StreamController<void> _metaChanges = StreamController<void>.broadcast();
  final StreamController<bool> _saveFailedC = StreamController<bool>.broadcast();
  Timer? _timer;
  Future<void> _writing = Future<void>.value();
  int _pending = 0;
  bool _saveFailed = false;
  late int _dirty;
  late String _lastBackup;

  /// Current state (immutable snapshot).
  AppState get state => _state;

  /// Emits the new state after every effective change (not the initial one).
  Stream<AppState> get stream => _changes.stream;

  /// Emits whenever backup/meta bookkeeping changes (dirty counter, last backup, snooze).
  Stream<void> get metaStream => _metaChanges.stream;

  /// True when the last write failed (web banner "Data not saved on this device").
  bool get saveFailed => _saveFailed;
  Stream<bool> get saveFailedStream => _saveFailedC.stream;

  /// Raw stored text for the crash screen.
  String get rawStored => _ds.readRaw();

  // ------------------------------------------------------------ core ----

  /// Apply a pure state transformation (web `update(fn)`). No-op when the
  /// result equals the current state.
  void update(AppState Function(AppState s) fn) {
    final next = fn(_state);
    if (identical(next, _state) || next == _state) return;
    _commit(next);
  }

  void _commit(AppState next) {
    _state = next;
    _pending++;
    _changes.add(next);
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (_debounce == Duration.zero) {
      _timer = null;
      _writing = _writing.then((_) => _persist());
    } else {
      _timer = Timer(_debounce, () {
        _timer = null;
        _writing = _writing.then((_) => _persist());
      });
    }
  }

  Future<void> _persist() async {
    if (_pending == 0) return;
    final n = _pending;
    _pending = 0;
    final ok = await _ds.save(_state);
    if (ok) {
      await _ds.setStr(StorageKeys.dirty, '${_dirty + n}');
      _dirty += n;
      _metaChanges.add(null);
    }
    if (_saveFailed == ok) {
      _saveFailed = !ok;
      _saveFailedC.add(_saveFailed);
    }
  }

  /// Write any pending change now (call on app pause / before exit).
  Future<void> flush() async {
    if (_timer != null) {
      _timer!.cancel();
      _timer = null;
      _writing = _writing.then((_) => _persist());
    }
    await _writing;
  }

  Future<void> dispose() async {
    await flush();
    await _changes.close();
    await _metaChanges.close();
    await _saveFailedC.close();
  }

  // ------------------------------------------------------ attendance ----

  AttendanceRecord? _rec(AppState s, String empId, String date) {
    for (final r in s.attendance) {
      if (r.date == date && r.employeeId == empId) return r;
    }
    return null;
  }

  /// Tick Present / un-tick (web `toggleAttendance`). Paid records and
  /// inactive employees are locked. A new tick removes an Absent mark.
  /// [siteId] = site for a new tick ('' / null = no site).
  void toggleAttendance({required String empId, required String date, String? siteId}) {
    update((s) {
      final emp = s.employeeById(empId);
      final rec = _rec(s, empId, date);
      if (rec != null) {
        if (rec.isPaid || (emp != null && !emp.active)) return s;
        return s.copyWith(attendance: s.attendance.where((r) => r.id != rec.id).toList());
      }
      if (emp == null || !emp.active) return s;
      return s.copyWith(
        attendance: [...s.attendance, AttendanceRecord.create(date, empId, siteId)],
        leaves: s.leaves.where((l) => !(l.employeeId == empId && l.date == date)).toList(),
      );
    });
  }

  /// Explicit "Absent": replaces a present record of that day (never a paid
  /// one) and adds the leave mark (web `markLeave`).
  void markLeave({required String empId, required String date}) {
    update((s) {
      final emp = s.employeeById(empId);
      if (emp == null || !emp.active) return s;
      final r = _rec(s, empId, date);
      if (r != null && r.isPaid) return s;
      return s.copyWith(
        attendance: r != null ? s.attendance.where((x) => x.id != r.id).toList() : s.attendance,
        leaves: s.hasLeave(empId, date)
            ? s.leaves
            : [...s.leaves, Leave(id: Leave.idFor(date, empId), employeeId: empId, date: date, createdAt: todayStr())],
      );
    });
  }

  /// Remove the Absent mark (web `clearLeave`).
  void clearLeave({required String empId, required String date}) {
    update((s) => s.hasLeave(empId, date)
        ? s.copyWith(leaves: s.leaves.where((l) => !(l.employeeId == empId && l.date == date)).toList())
        : s);
  }

  /// Does un-ticking this record lose data worth confirming? (OT / allowances)
  static bool attendanceHasExtras(AttendanceRecord rec) =>
      rec.otHours > 0 || rec.otAmount > 0 || rec.allowanceIds.isNotEmpty || rec.extraAllowances.isNotEmpty;

  /// Edit an unpaid record of an active employee (the web `patchRec`).
  void patchAttendance(String recId, AttendanceRecord Function(AttendanceRecord r) fn) {
    update((s) {
      final r = s.attendance.where((x) => x.id == recId).firstOrNull;
      if (r == null || r.isPaid) return s;
      final emp = s.employeeById(r.employeeId);
      if (emp != null && !emp.active) return s;
      return s.copyWith(attendance: s.attendance.map((x) => x.id == recId ? fn(x) : x).toList());
    });
  }

  /// Change the site of a record ('' / null = no site).
  void setAttendanceSite(String recId, String? siteId) =>
      patchAttendance(recId, (r) => r.copyWith(siteId: (siteId == null || siteId.isEmpty) ? null : siteId));

  /// Toggle one of the employee's standing allowances on a record; turning it
  /// off also drops the per-day amount override.
  void toggleAllowance(String recId, String allowanceId) => patchAttendance(recId, (r) {
        final on = r.allowanceIds.contains(allowanceId);
        final am = {...r.allowanceAmounts};
        if (on) am.remove(allowanceId);
        return r.copyWith(
          allowanceIds: on ? r.allowanceIds.where((x) => x != allowanceId).toList() : [...r.allowanceIds, allowanceId],
          allowanceAmounts: am,
        );
      });

  /// Per-day amount for a standing allowance ([n] equal to the default clears the override).
  void setAllowanceAmount(String recId, Allowance al, double n) => patchAttendance(recId, (r) {
        final am = {...r.allowanceAmounts};
        if (n == al.amount) {
          am.remove(al.id);
        } else {
          am[al.id] = n;
        }
        return r.copyWith(allowanceAmounts: am);
      });

  /// Add an ad-hoc allowance (max 5 per day). Amount text is parsed strictly;
  /// returns false when invalid / full.
  bool addExtraAllowance(String recId, String label, String amountText) {
    final v = parseNum(amountText);
    final r = _state.attendance.where((x) => x.id == recId).firstOrNull;
    if (r == null || v.isNaN || v <= 0 || r.extraAllowances.length >= 5) return false;
    patchAttendance(
      recId,
      (x) => x.copyWith(
        extraAllowances: [...x.extraAllowances, ExtraAllowance(label: label, amount: v < 10000000 ? r2(v) : 10000000)].take(5).toList(),
      ),
    );
    return true;
  }

  void setExtraAllowanceAmount(String recId, int index, double n) => patchAttendance(
        recId,
        (r) => r.copyWith(extraAllowances: [
          for (var k = 0; k < r.extraAllowances.length; k++) k == index ? r.extraAllowances[k].copyWith(amount: n) : r.extraAllowances[k],
        ]),
      );

  void removeExtraAllowance(String recId, int index) => patchAttendance(
        recId,
        (r) => r.copyWith(extraAllowances: [
          for (var k = 0; k < r.extraAllowances.length; k++)
            if (k != index) r.extraAllowances[k],
        ]),
      );

  /// `hours` | `amount`
  void setOtMode(String recId, String mode) => patchAttendance(recId, (r) => r.copyWith(otMode: mode == 'amount' ? 'amount' : 'hours'));
  void setOtHours(String recId, double hours) => patchAttendance(recId, (r) => r.copyWith(otHours: hours));
  void setOtAmount(String recId, double amount) => patchAttendance(recId, (r) => r.copyWith(otAmount: amount));

  /// Parse + clamp what the OT box accepts (web `OtInput.commit`): invalid or
  /// negative -> 0; hours max 24; amount max 1e7; 2 decimals.
  static double clampOt(String text, {required bool amount}) {
    final v = parseNum(text);
    if (v.isNaN || v < 0) return 0;
    final x = r2(v);
    return amount ? (x < 10000000 ? x : 10000000) : (x < 24 ? x : 24);
  }

  // ----------------------------------------------------------- sites ----

  /// Add a site. Returns the new site or the validation error.
  Result<Site> addSite(SiteInput i) {
    final v = checkSite(i.name, i.type, i.amount);
    if (!v.isOk) return Result.fail(v.error!);
    final site = Site(
      id: Ids.next(),
      name: v.value!.name,
      type: i.type,
      contractAmount: v.value!.ca,
      materialIncluded: i.type == 'contract' ? i.materialIncluded : false,
      createdAt: todayStr(),
      status: SiteStatus.active,
      clientName: _cut(jsTrim(i.clientName), 100),
      clientPhone: _cut(jsTrim(i.clientPhone), 30),
      location: _cut(jsTrim(i.location), 300),
    );
    update((s) => s.copyWith(sites: [...s.sites, site]));
    return Result.ok(site);
  }

  /// Edit a site.
  Result<Site> editSite(String id, SiteInput i) {
    final cur = _state.siteById(id);
    if (cur == null) return const Result.fail('Site not found.');
    final v = checkSite(i.name, i.type, i.amount);
    if (!v.isOk) return Result.fail(v.error!);
    final next = cur.copyWith(
      name: v.value!.name,
      type: i.type,
      contractAmount: v.value!.ca,
      materialIncluded: i.type == 'contract' ? i.materialIncluded : false,
      clientName: _cut(jsTrim(i.clientName), 100),
      clientPhone: _cut(jsTrim(i.clientPhone), 30),
      location: _cut(jsTrim(i.location), 300),
    );
    update((s) => s.copyWith(sites: s.sites.map((x) => x.id == id ? next : x).toList()));
    return Result.ok(next);
  }

  /// Number of expenses recorded on a site (for the "Change materials setting?" confirm).
  int expenseCountForSite(String siteId) => _state.expenses.where((e) => e.siteId == siteId).length;

  /// Delete a site and what hangs on it: receipts, expenses (credit purchases
  /// go too), estimates; attendance stays but loses its site (web `askDeleteSite`).
  void deleteSite(String id) => update((s) => s.copyWith(
        sites: s.sites.where((x) => x.id != id).toList(),
        siteReceipts: s.siteReceipts.where((x) => x.siteId != id).toList(),
        expenses: s.expenses.where((x) => x.siteId != id).toList(),
        estimates: s.estimates.where((x) => x.siteId != id).toList(),
        attendance: s.attendance.map((a) => a.siteId == id ? a.copyWith(siteId: null) : a).toList(),
        payouts: s.payouts.map((p) => p.bonusSiteId == id ? p.withoutBonusSite() : p).toList(),
      ));

  /// Change status (active | onhold | completed | cancelled). Nothing changes
  /// when status, date and reason are all unchanged.
  Result<Site> setSiteStatus(String id, SiteStatusInput i) {
    final cur = _state.siteById(id);
    if (cur == null) return const Result.fail('Site not found.');
    if (i.date.isEmpty) return const Result.fail('Pick a date.');
    final rs = _cut(jsTrim(i.reason), 500);
    final next = cur.copyWith(status: i.status, statusDate: i.date, statusReason: rs);
    update((s) => s.copyWith(sites: s.sites.map((x) => x.id == id ? next : x).toList()));
    return Result.ok(next);
  }

  /// Re-open a site: status active, today, no reason.
  void reopenSite(String id) => update((s) => s.copyWith(
        sites: s.sites.map((x) => x.id == id ? x.copyWith(status: SiteStatus.active, statusDate: todayStr(), statusReason: '') : x).toList(),
      ));

  // ------------------------------------------------- money received ----

  Result<SiteReceipt> addReceipt(ReceiptInput i) {
    final st = _state.siteById(i.siteId);
    final a = parseNum(i.amount);
    if (st == null) return const Result.fail('Choose a site.');
    if (!(a > 0)) return const Result.fail('Enter an amount greater than 0.');
    if (i.date.isEmpty) return const Result.fail('Pick a date.');
    final rec = SiteReceipt(
      id: Ids.next(),
      siteId: st.id,
      amount: r2(a),
      date: i.date,
      note: _cut(jsTrim(i.note), 300),
      kind: i.kind == 'extra' ? 'extra' : 'contract',
    );
    update((s) => s.copyWith(siteReceipts: [...s.siteReceipts, rec]));
    return Result.ok(rec);
  }

  Result<SiteReceipt> editReceipt(String id, ReceiptInput i) {
    final cur = _state.siteReceipts.where((x) => x.id == id).firstOrNull;
    if (cur == null) return const Result.fail('Payment not found.');
    final a = parseNum(i.amount);
    if (!(a > 0)) return const Result.fail('Enter an amount greater than 0.');
    if (i.date.isEmpty) return const Result.fail('Pick a date.');
    final next = cur.copyWith(amount: r2(a), date: i.date, note: _cut(jsTrim(i.note), 300), kind: i.kind == 'extra' ? 'extra' : 'contract');
    update((s) => s.copyWith(siteReceipts: s.siteReceipts.map((x) => x.id == id ? next : x).toList()));
    return Result.ok(next);
  }

  void deleteReceipt(String id) => update((s) => s.copyWith(siteReceipts: s.siteReceipts.where((x) => x.id != id).toList()));

  // -------------------------------------------------------- expenses ----

  Expense _expenseFrom(ExpenseInput i, double amount, String sn, String id) {
    final st = (i.siteId != null && i.siteId!.isNotEmpty) ? _state.siteById(i.siteId) : null;
    final auto = defaultBillable(i.category, st);
    final bill = st == null ? false : (i.billable ?? auto);
    return Expense(
      id: id,
      siteId: st?.id,
      category: ExpCat.keys.contains(i.category) ? i.category : 'other',
      amount: r2(amount),
      date: i.date,
      note: _cut(jsTrim(i.note), 300),
      billable: bill,
      supplier: sn,
      payMode: i.payMode == 'credit' ? 'credit' : 'cash',
    );
  }

  Result<Expense> _checkExpense(ExpenseInput i, String id) {
    final a = parseNum(i.amount);
    if (!(a > 0)) return const Result.fail('Enter an amount greater than 0.');
    if (i.date.isEmpty) return const Result.fail('Pick a date.');
    final sn = _cut(jsTrim(i.supplier), 60);
    if (i.payMode == 'credit' && sn.isEmpty) return const Result.fail('Enter the shop / supplier name for a credit purchase.');
    return Result.ok(_expenseFrom(i, a, sn, id));
  }

  Result<Expense> addExpense(ExpenseInput i) {
    final r = _checkExpense(i, Ids.next());
    if (r.isOk) update((s) => s.copyWith(expenses: [...s.expenses, r.value!]));
    return r;
  }

  Result<Expense> editExpense(String id, ExpenseInput i) {
    if (!_state.expenses.any((x) => x.id == id)) return const Result.fail('Expense not found.');
    final r = _checkExpense(i, id);
    if (r.isOk) update((s) => s.copyWith(expenses: s.expenses.map((x) => x.id == id ? r.value! : x).toList()));
    return r;
  }

  void deleteExpense(String id) => update((s) => s.copyWith(expenses: s.expenses.where((x) => x.id != id).toList()));

  /// Flip "Included in contract (our cost)" <-> "Charge to client".
  void toggleExpenseBillable(String id) =>
      update((s) => s.copyWith(expenses: s.expenses.map((e) => e.id == id ? e.copyWith(billable: !e.billable) : e).toList()));

  // ------------------------------------------------ supplier payments ----

  /// Pay a supplier. The shown name is the ledger spelling when the supplier
  /// is known (same name in any case = one supplier).
  Result<SupplierPayment> addSupplierPayment(SupplierPaymentInput i) {
    final led = supplierLedger(_state);
    final key = supKey(i.supplier);
    final cur = led.where((x) => x.key == key).firstOrNull;
    final shown = cur != null ? cur.name : _cut(jsTrim(i.supplier), 60);
    if (shown.isEmpty) return const Result.fail('Enter the shop / supplier name.');
    final a = parseNum(i.amount);
    if (!(a > 0)) return const Result.fail('Enter an amount greater than 0.');
    if (i.date.isEmpty) return const Result.fail('Pick a date.');
    final p = SupplierPayment(id: Ids.next(), supplier: shown, amount: r2(a), date: i.date, note: _cut(jsTrim(i.note), 300));
    update((s) => s.copyWith(supplierPayments: [...s.supplierPayments, p]));
    return Result.ok(p);
  }

  Result<SupplierPayment> editSupplierPayment(String id, SupplierPaymentInput i) {
    final cur = _state.supplierPayments.where((x) => x.id == id).firstOrNull;
    if (cur == null) return const Result.fail('Payment not found.');
    final a = parseNum(i.amount);
    if (!(a > 0)) return const Result.fail('Enter an amount greater than 0.');
    if (i.date.isEmpty) return const Result.fail('Pick a date.');
    final next = cur.copyWith(amount: r2(a), date: i.date, note: _cut(jsTrim(i.note), 300));
    update((s) => s.copyWith(supplierPayments: s.supplierPayments.map((x) => x.id == id ? next : x).toList()));
    return Result.ok(next);
  }

  void deleteSupplierPayment(String id) =>
      update((s) => s.copyWith(supplierPayments: s.supplierPayments.where((x) => x.id != id).toList()));

  // -------------------------------------------------------- employees ----

  /// Is there already an employee with this name (case-insensitive)?
  bool employeeNameExists(String name, {String? exceptId}) {
    final q = jsTrim(name).toLowerCase();
    return _state.employees.any((e) => e.id != exceptId && jsTrim(e.name).toLowerCase() == q);
  }

  /// New allowance id for the employee form.
  static String newAllowanceId() => Ids.next();

  Result<Employee> addEmployee(EmployeeInput i) {
    final v = checkEmployee(i);
    if (!v.isOk) return Result.fail(v.error!, v.errorVars);
    final d = v.value!;
    final e = Employee(
      id: Ids.next(),
      name: d.name,
      dailyWage: d.dailyWage,
      otRate: d.otRate,
      allowances: d.allowances,
      active: d.active,
      role: d.role,
      phone: d.phone,
      leftOn: d.leftOn,
      leftNote: d.leftNote,
    );
    update((s) => s.copyWith(employees: [...s.employees, e]));
    return Result.ok(e);
  }

  Result<Employee> editEmployee(String id, EmployeeInput i) {
    final cur = _state.employeeById(id);
    if (cur == null) return const Result.fail('Employee not found.');
    final v = checkEmployee(i);
    if (!v.isOk) return Result.fail(v.error!, v.errorVars);
    final d = v.value!;
    final next = cur.copyWith(
      name: d.name,
      dailyWage: d.dailyWage,
      otRate: d.otRate,
      allowances: d.allowances,
      active: d.active,
      role: d.role,
      phone: d.phone,
      leftOn: d.leftOn,
      leftNote: d.leftNote,
    );
    update((s) => s.copyWith(employees: s.employees.map((x) => x.id == id ? next : x).toList()));
    return Result.ok(next);
  }

  /// Make inactive (sets "left on" to today when empty) / active again
  /// (clears left-on and note) — the buttons on the employee page.
  void setEmployeeActive(String id, bool active) => update((s) => s.copyWith(
        employees: s.employees
            .map((x) => x.id != id
                ? x
                : (active
                    ? x.copyWith(active: true, leftOn: '', leftNote: '')
                    : x.copyWith(active: false, leftOn: x.leftOn.isNotEmpty ? x.leftOn : todayStr())))
            .toList(),
      ));

  /// Delete an employee with all their attendance, absences and payments.
  void deleteEmployee(String id) => update((s) => s.copyWith(
        employees: s.employees.where((x) => x.id != id).toList(),
        attendance: s.attendance.where((a) => a.employeeId != id).toList(),
        leaves: s.leaves.where((l) => l.employeeId != id).toList(),
        payouts: s.payouts.where((p) => p.employeeId != id).toList(),
      ));

  // ---------------------------------------------------------- payouts ----

  /// Record a payment of [paid] rupees for the days in [g] (see
  /// `allUnpaidGroup` / `toPayView`), with an optional [bonus] on top (a labour
  /// cost of [bonusSiteId], or general). No wages + a bonus = the bonus alone.
  /// Returns an error text key when an amount is invalid.
  Result<void> markPaid(PayGroup g, double paid, {List<String> siteIds = const [], String note = '', double bonus = 0, String bonusNote = '', String? bonusSiteId}) {
    if (!bonusOk(bonus)) return const Result.fail('Enter a bonus of 0 or more (up to 1,000,000,000).');
    if (!payAmountOk(g, paid) && !isBonusOnlyPay(g, paid, bonus)) return const Result.fail('Enter an amount more than 0 (up to 1,000,000,000).');
    final site = _state.siteById(bonusSiteId ?? '') == null ? null : bonusSiteId;
    update((s) => applyPayout(s, g, r2(paid), siteIds: siteIds, note: note, bonus: r2(bonus), bonusNote: _cut(jsTrim(bonusNote), 200), bonusSiteId: site));
    return const Result.ok(null);
  }

  /// Undo one payment: its days become unpaid again, balance returns.
  void undoPayout(String payoutId) => update((s) => applyUndoPayout(s, payoutId));

  // -------------------------------------------------------- estimates ----

  String nextEstimateNo() => estNext(_state.estimates);

  /// Save (create or replace by id) a validated estimate (see `buildEstimate`).
  Result<Estimate> saveEstimate(EstimateDraft d, {required String siteId, Estimate? existing}) {
    final site = _state.siteById(siteId);
    if (site == null) return const Result.fail('Site not found.');
    final r = buildEstimate(d, site: site, existing: existing, allEstimates: _state.estimates, newId: Ids.next());
    if (!r.isOk) return r;
    final out = r.value!;
    saveEstimatePrefs(by: out.preparedBy, phone: out.phone, title: out.title);
    update((s) => s.copyWith(
          estimates: existing != null ? s.estimates.map((x) => x.id == existing.id ? out : x).toList() : [...s.estimates, out],
        ));
    return Result.ok(out);
  }

  /// Duplicate an estimate with a new number and today's date.
  Result<Estimate> duplicateEstimate(String id) {
    final e = _state.estimates.where((x) => x.id == id).firstOrNull;
    if (e == null) return const Result.fail('Estimate not found.');
    if (_state.estimates.length >= Limits.estMax) return const Result.fail('You already have 200 saved estimates. Delete some old ones first.');
    final c = e.copyWith(id: Ids.next(), no: estNext(_state.estimates), date: todayStr(), createdAt: todayStr());
    update((s) => s.copyWith(estimates: [...s.estimates, c]));
    return Result.ok(c);
  }

  void deleteEstimate(String id) => update((s) => s.copyWith(estimates: s.estimates.where((x) => x.id != id).toList()));

  /// Last "prepared by / phone / title" used in an estimate (`sitepay_est_prefs`).
  ({String by, String phone, String title}) estimatePrefs() {
    try {
      final raw = _ds.getStr(StorageKeys.estPrefs);
      if (raw.isEmpty) return (by: '', phone: '', title: '');
      final o = jsonDecode(raw);
      if (o is Map) return (by: str(o['by'], 80), phone: str(o['phone'], 20), title: str(o['title'], 80));
    } catch (_) {/* ignore */}
    return (by: '', phone: '', title: '');
  }

  void saveEstimatePrefs({required String by, required String phone, required String title}) {
    _ds.setStr(StorageKeys.estPrefs, jsonEncode({'by': by, 'phone': phone, 'title': title}));
  }

  /// Optional business details (letterhead of PDF documents).
  BusinessDetails businessDetails() => BusinessDetails.decode(_ds.getStr(StorageKeys.business));

  void saveBusinessDetails(BusinessDetails d) {
    final raw = d.encode();
    raw.isEmpty ? _ds.remove(StorageKeys.business) : _ds.setStr(StorageKeys.business, raw);
  }

  // ------------------------------------------------ backup / restore ----

  /// The backup file text (pretty JSON of the whole state).
  String exportBackup() => encodeBackup(_state);

  /// Check a backup text without changing anything (show the counts, ask the
  /// user, then call [applyRestore]).
  RestorePlan prepareRestore(String text) => decodeBackup(text);

  /// Replace all data with a checked backup.
  void applyRestore(RestorePlan plan) {
    if (!plan.isOk) return;
    final s = plan.state!;
    _state = s;
    _pending++;
    _changes.add(s);
    _schedule();
  }

  BackupMeta get backupMeta => BackupMeta(
        dirty: _dirty,
        lastBackup: _lastBackup,
        snoozeUntil: _ds.getInt(StorageKeys.backupSnooze),
      );

  /// A backup was just saved / shared / copied: remember today, reset the counter.
  Future<void> markBackup() async {
    final t0 = todayStr();
    await _ds.setStr(StorageKeys.lastBackup, t0);
    await _ds.setStr(StorageKeys.dirty, '0');
    _lastBackup = t0;
    _dirty = 0;
    _metaChanges.add(null);
  }

  /// "Later": hide the reminder for 6 hours.
  Future<void> snoozeBackup() async {
    await _ds.setStr(StorageKeys.backupSnooze, '${AppClock.now().millisecondsSinceEpoch + 6 * 3600 * 1000}');
    _metaChanges.add(null);
  }

  /// web `BackupBanner` rules: shows when there is data and never backed up,
  /// or there are changes since the last backup and the last backup was not
  /// today; hidden while snoozed. Null = hidden.
  BackupReminder? backupReminder() {
    final hasData = _state.sites.length + _state.employees.length + _state.attendance.length > 0;
    final never = _lastBackup.isEmpty;
    final now = AppClock.now();
    if (!hasData || (!never && (_dirty < 1 || _lastBackup == todayStr())) || now.millisecondsSinceEpoch < _ds.getInt(StorageKeys.backupSnooze)) {
      return null;
    }
    return BackupReminder(never: never, night: now.hour >= 21);
  }

  // ------------------------------------------------ first run / reset ----

  bool get setupDone => _ds.getStr(StorageKeys.setupDone).isNotEmpty;
  Future<void> markSetupDone() => _ds.setStr(StorageKeys.setupDone, '1');

  bool get promptSeenToday => _ds.getStr(StorageKeys.promptDate) == todayStr();
  Future<void> markPromptSeen() => _ds.setStr(StorageKeys.promptDate, todayStr());

  /// Should the first-run setup tour open? (no sites, no staff, not done before)
  bool get needsSetup => _state.sites.isEmpty && _state.employees.isEmpty && !setupDone;

  /// "Erase all data": removes the data, setup / prompt / backup / estimate-prefs keys.
  Future<void> eraseAll() async {
    _timer?.cancel();
    _timer = null;
    await _writing;
    _pending = 0;
    for (final k in StorageKeys.eraseOnReset) {
      await _ds.remove(k);
    }
    _lastBackup = '';
    _state = AppState.empty;
    _changes.add(_state);
    _metaChanges.add(null);
  }
}

String _cut(String s, int n) => s.length > n ? s.substring(0, n) : s;
