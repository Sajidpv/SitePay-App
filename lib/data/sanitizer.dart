/// Dart port of the web `sanitizeState`: rebuilds a state from an allow-list.
/// Used on every load and every restore; anything malformed is repaired or
/// dropped (counted in [SanitizeResult.dropped]).
library;

import '../core/constants/limits.dart';
import '../core/utils/dates.dart';
import '../core/utils/ids.dart';
import '../core/utils/js_compat.dart';
import 'models/app_state.dart';
import 'models/attendance.dart';
import 'models/employee.dart';
import 'models/estimate.dart';
import 'models/money.dart';
import 'models/payout.dart';
import 'models/site.dart';

class SanitizeResult {
  const SanitizeResult(this.state, this.dropped);
  final AppState state;
  final int dropped;
}

const Set<String> _badIds = {'__proto__', 'constructor', 'prototype', 'hasOwnProperty', 'toString', 'valueOf'};
final RegExp _safeIdRe = RegExp(r'^[A-Za-z0-9_.:-]{1,100}$');
final RegExp _numStrRe = RegExp(r'^\d{1,10}(\.\d{1,6})?$');

bool _isObj(Object? x) => x is Map;

/// web `safeId`: `[\w.:-]{1,100}` and not a prototype-pollution name.
String? safeId(Object? x) => (x is String && _safeIdRe.hasMatch(x) && !_badIds.contains(x)) ? x : null;

/// web `numOrNull(x, max)`: finite number 0..max (numeric strings like "500"
/// accepted), rounded to 2 decimals; anything else -> null.
double? numOrNull(Object? x, [double? max]) {
  Object? v = x;
  if (v is String && _numStrRe.hasMatch(jsTrim(v))) v = double.parse(jsTrim(v));
  if (v is num && v.isFinite && v >= 0 && v <= (max ?? 1e9)) return r2(v);
  return null;
}

/// web `N(x, max)`: numOrNull or 0.
double _n(Object? x, [double? max]) => numOrNull(x, max) ?? 0;

Estimate? _sanEstimate(Map<dynamic, dynamic> x, Set<String> seen, int i, Set<String> siteIds) {
  final id = safeId(x['id']) ?? 'q$i-${Ids.next()}';
  final siteId = safeId(x['siteId']);
  if (seen.contains(id) || siteId == null || !siteIds.contains(siteId)) return null;
  List<T> rows<T>(Object? a, T? Function(Map<dynamic, dynamic>) mk) {
    final o = <T>[];
    if (a is List) {
      for (final r in a.take(Limits.estRows)) {
        final v = _isObj(r) ? mk(r as Map<dynamic, dynamic>) : null;
        if (v != null) o.add(v);
      }
    }
    return o;
  }

  final materials = rows<EstMaterial>(x['materials'], (r) {
    final name = trimS(r['name'], 100);
    return name.isNotEmpty
        ? EstMaterial(name: name, qty: numOrNull(r['qty']), unit: trimS(r['unit'], 20), rate: numOrNull(r['rate']))
        : null;
  });
  final contractItems = rows<EstContractItem>(x['contractItems'], (r) {
    final name = trimS(r['name'], 100);
    if (name.isEmpty) return null;
    final kind = r['kind'];
    return EstContractItem(
        kind: (kind is String && Limits.estKinds.contains(kind)) ? kind : 'other',
        name: name,
        qty: numOrNull(r['qty']),
        amount: numOrNull(r['amount']));
  });
  return Estimate(
    id: id,
    siteId: siteId,
    no: trimS(x['no'], 30),
    title: trimS(x['title'], 80),
    date: dateOk(x['date']) ? x['date'] as String : '',
    preparedBy: trimS(x['preparedBy'], 80),
    phone: trimS(x['phone'], 20),
    clientName: trimS(x['clientName'], 80),
    clientPhone: trimS(x['clientPhone'], 20),
    notes: str(x['notes'], 2000),
    materials: materials,
    contractItems: contractItems,
    contractLump: numOrNull(x['contractLump']),
    createdAt: dateOk(x['createdAt']) ? x['createdAt'] as String : '',
  );
}

/// Sanitise decoded JSON (anything) into a valid [AppState].
SanitizeResult sanitizeState(Object? raw) {
  var dropped = 0;
  if (!_isObj(raw)) return const SanitizeResult(AppState.empty, 0);
  final src = raw as Map<dynamic, dynamic>;

  List<T> take<T>(String k, T? Function(Map<dynamic, dynamic> x, Set<String> seen, int i) fn, String Function(T) idOf) {
    final seen = <String>{};
    final res = <T>[];
    final arr = src[k] is List ? src[k] as List<dynamic> : const <dynamic>[];
    if (arr.length > Limits.maxRows) dropped += arr.length - Limits.maxRows;
    var i = 0;
    for (final x in arr.take(Limits.maxRows)) {
      T? r;
      try {
        r = _isObj(x) ? fn(x as Map<dynamic, dynamic>, seen, i) : null;
      } catch (_) {
        r = null;
      }
      if (r != null) {
        seen.add(idOf(r));
        res.add(r);
      } else {
        dropped++;
      }
      i++;
    }
    return res;
  }

  String? idOr(Map<dynamic, dynamic> x, Set<String> seen, String pre, int i) {
    final id = safeId(x['id']) ?? '$pre$i-${Ids.next()}';
    return seen.contains(id) ? null : id;
  }

  // sites
  final sites = take<Site>('sites', (x, seen, i) {
    final id = idOr(x, seen, 's', i);
    final name = trimS(x['name'], 80);
    if (id == null || name.isEmpty) return null;
    final type = x['type'] == 'contract' ? 'contract' : 'normal';
    final st = x['status'];
    return Site(
      id: id,
      name: name,
      type: type,
      contractAmount: type == 'contract' ? numOrNull(x['contractAmount']) : null,
      createdAt: dateOk(x['createdAt']) ? x['createdAt'] as String : '',
      // Unknown statuses become 'active' (the web app lets a few prototype
      // names such as "constructor" through by accident; not reproduced).
      status: (st is String && SiteStatus.all.contains(st)) ? st : SiteStatus.active,
      statusDate: dateOk(x['statusDate']) ? x['statusDate'] as String : '',
      statusReason: str(x['statusReason'], 500),
      clientName: trimS(x['clientName'], 80),
      clientPhone: trimS(x['clientPhone'], 20),
      location: str(x['location'], 300),
      materialIncluded: x['materialIncluded'] is bool ? x['materialIncluded'] as bool : null,
    );
  }, (s) => s.id);
  final siteIds = sites.map((s) => s.id).toSet();

  // estimates (max 200, each with max 200 rows per list)
  final estimates = <Estimate>[];
  final estSrc = src['estimates'] is List ? src['estimates'] as List<dynamic> : const <dynamic>[];
  if (estSrc.length > Limits.estMax) dropped += estSrc.length - Limits.estMax;
  final estSeen = <String>{};
  var ei = 0;
  for (final x in estSrc.take(Limits.estMax)) {
    Estimate? r;
    try {
      r = _isObj(x) ? _sanEstimate(x as Map<dynamic, dynamic>, estSeen, ei, siteIds) : null;
    } catch (_) {
      r = null;
    }
    if (r != null) {
      estSeen.add(r.id);
      estimates.add(r);
    } else {
      dropped++;
    }
    ei++;
  }

  // employees
  final employees = take<Employee>('employees', (x, seen, i) {
    final id = idOr(x, seen, 'e', i);
    final name = trimS(x['name'], 80);
    if (id == null || name.isEmpty) return null;
    final aSeen = <String>{};
    final allowances = <Allowance>[];
    final aList = x['allowances'] is List ? (x['allowances'] as List<dynamic>).take(50).toList() : const <dynamic>[];
    for (var j = 0; j < aList.length; j++) {
      final a = aList[j];
      if (!_isObj(a)) continue;
      final am = a as Map<dynamic, dynamic>;
      var aid = safeId(am['id']);
      if (aid == null || aSeen.contains(aid)) aid = 'a$j-${Ids.next()}';
      final amt = numOrNull(am['amount']);
      final label = trimS(am['label'], 60);
      if (amt == null || label.isEmpty) continue;
      aSeen.add(aid);
      allowances.add(Allowance(id: aid, label: label, amount: amt));
    }
    return Employee(
      id: id,
      name: name,
      role: trimS(x['role'], 60),
      phone: trimS(x['phone'], 20),
      active: x['active'] != false,
      dailyWage: _n(x['dailyWage']),
      otRate: numOrNull(x['otRate']),
      allowances: allowances,
      leftOn: dateOk(x['leftOn']) ? x['leftOn'] as String : '',
      leftNote: str(x['leftNote'], 300),
    );
  }, (e) => e.id);
  final empIds = employees.map((e) => e.id).toSet();

  // money received
  final siteReceipts = take<SiteReceipt>('siteReceipts', (x, seen, i) {
    final id = idOr(x, seen, 'r', i);
    final siteId = safeId(x['siteId']);
    final amount = numOrNull(x['amount']);
    if (id == null || siteId == null || !siteIds.contains(siteId) || amount == null || !dateOk(x['date'])) return null;
    return SiteReceipt(
      id: id,
      siteId: siteId,
      amount: amount,
      date: x['date'] as String,
      note: str(x['note'], 500),
      kind: x['kind'] == 'extra' ? 'extra' : 'contract',
    );
  }, (e) => e.id);

  // expenses
  final expenses = take<Expense>('expenses', (x, seen, i) {
    final id = idOr(x, seen, 'x', i);
    final amount = numOrNull(x['amount']);
    if (id == null || amount == null || !dateOk(x['date'])) return null;
    final supplier = trimS(x['supplier'], 60);
    final cat = x['category'];
    return Expense(
      id: id,
      siteId: safeId(x['siteId']),
      category: (cat is String && ExpCat.keys.contains(cat)) ? cat : 'other',
      amount: amount,
      date: x['date'] as String,
      note: str(x['note'], 500),
      billable: x['billable'] == true,
      supplier: supplier,
      payMode: (x['payMode'] == 'credit' && supplier.isNotEmpty) ? 'credit' : 'cash',
    );
  }, (e) => e.id);

  final supplierPayments = take<SupplierPayment>('supplierPayments', (x, seen, i) {
    final id = idOr(x, seen, 'sp', i);
    final amount = numOrNull(x['amount']);
    final supplier = trimS(x['supplier'], 60);
    if (id == null || amount == null || !(amount > 0) || !dateOk(x['date']) || supplier.isEmpty) return null;
    return SupplierPayment(id: id, supplier: supplier, amount: amount, date: x['date'] as String, note: str(x['note'], 500));
  }, (e) => e.id);

  // payouts (history)
  final payouts = take<Payout>('payouts', (x, seen, i) {
    final id = idOr(x, seen, 'p', i);
    final employeeId = safeId(x['employeeId']);
    if (id == null || employeeId == null || !dateOk(x['from']) || !dateOk(x['to'])) return null;
    List<String> ids(Object? a) => a is List
        ? a.take(Limits.maxRows).map(safeId).whereType<String>().toList()
        : <String>[];
    final total = _n(x['total']);
    // old payouts have no amount/due: they were paid in full
    final amountRaw = numOrNull(x['amount']);
    final amount = amountRaw ?? total;
    final dueIn = x['due'];
    final prevRaw = (dueIn is num && dueIn.isFinite) ? dueIn : null;
    final due = (prevRaw != null && prevRaw >= -1e9 && prevRaw <= 2e9) ? r2(prevRaw) : total;
    final bonus = _n(x['bonus']);
    final bonusSite = safeId(x['bonusSiteId']);
    return Payout(
      id: id,
      employeeId: employeeId,
      from: x['from'] as String,
      to: x['to'] as String,
      createdAt: dateOk(x['createdAt']) ? x['createdAt'] as String : x['to'] as String,
      siteIds: ids(x['siteIds']),
      filterNote: str(x['filterNote'], 500),
      attendanceIds: ids(x['attendanceIds']),
      days: _n(x['days'], 100000).floor(),
      wages: _n(x['wages']),
      allowances: _n(x['allowances']),
      ot: _n(x['ot']),
      total: total,
      due: due,
      amount: amount,
      carry: r2(due - amount),
      bonus: bonus,
      bonusNote: bonus > 0 ? trimS(x['bonusNote'], 200) : '',
      bonusSiteId: (bonus > 0 && bonusSite != null && siteIds.contains(bonusSite)) ? bonusSite : null,
    );
  }, (e) => e.id);
  final payIds = payouts.map((p) => p.id).toSet();

  // attendance
  final pairSeen = <String>{};
  final attendance = take<AttendanceRecord>('attendance', (x, seen, i) {
    final employeeId = safeId(x['employeeId']);
    if (employeeId == null || !empIds.contains(employeeId) || !dateOk(x['date'])) return null;
    final date = x['date'] as String;
    final pair = '$date|$employeeId';
    if (pairSeen.contains(pair)) return null;
    final xid = safeId(x['id']);
    final id = (xid != null && !seen.contains(xid)) ? xid : '${date}_$employeeId';
    if (seen.contains(id)) return null;
    pairSeen.add(pair);
    final pid = safeId(x['payoutId']);
    final payoutId = (pid != null && payIds.contains(pid)) ? pid : null;
    final amts = <String, double>{};
    if (x['allowanceAmts'] is Map) {
      final m = x['allowanceAmts'] as Map<dynamic, dynamic>;
      for (final k in m.keys.take(50)) {
        final kid = safeId(k);
        final v = numOrNull(m[k]);
        if (kid != null && v != null) amts[kid] = v;
      }
    }
    final ovr = <String, double>{};
    if (x['allowanceAmounts'] is Map) {
      final m = x['allowanceAmounts'] as Map<dynamic, dynamic>;
      for (final k in m.keys.take(50)) {
        final kid = safeId(k);
        final v = numOrNull(m[k], 1e7);
        if (kid != null && v != null) ovr[kid] = v;
      }
    }
    final extra = <ExtraAllowance>[];
    if (x['extraAllowances'] is List) {
      for (final e in (x['extraAllowances'] as List<dynamic>).take(5)) {
        if (!_isObj(e)) continue;
        final em = e as Map<dynamic, dynamic>;
        final lb = trimS(em['label'], 40);
        final am = numOrNull(em['amount'], 1e7);
        if (lb.isNotEmpty && am != null) extra.add(ExtraAllowance(label: lb, amount: am));
      }
    }
    final sid = safeId(x['siteId']);
    final otH = _n(x['otHours'], 24);
    return AttendanceRecord(
      id: id,
      date: date,
      employeeId: employeeId,
      siteId: (sid != null && siteIds.contains(sid)) ? sid : null,
      otHours: otH < 24 ? otH : 24,
      otMode: x['otMode'] == 'amount' ? 'amount' : 'hours',
      otAmount: _n(x['otAmount']),
      allowanceAmounts: ovr,
      extraAllowances: extra,
      allowanceIds: x['allowanceIds'] is List
          ? (x['allowanceIds'] as List<dynamic>).take(50).map(safeId).whereType<String>().toList()
          : <String>[],
      payoutId: payoutId,
      wage: payoutId != null ? numOrNull(x['wage']) : null,
      otRateUsed: payoutId != null ? numOrNull(x['otRateUsed']) : null,
      otAmountPaid: payoutId != null ? numOrNull(x['otAmountPaid']) : null,
      allowanceAmts: payoutId != null ? amts : <String, double>{},
    );
  }, (e) => e.id);

  // leaves ('Absent' marks): one per employee+date; a present record on that day wins
  final attPairs = attendance.map((r) => '${r.date}|${r.employeeId}').toSet();
  final lvSeen = <String>{};
  final leaves = take<Leave>('leaves', (x, seen, i) {
    final employeeId = safeId(x['employeeId']);
    if (employeeId == null || !empIds.contains(employeeId) || !dateOk(x['date'])) return null;
    final date = x['date'] as String;
    final pair = '$date|$employeeId';
    if (lvSeen.contains(pair) || attPairs.contains(pair)) return null;
    final id = Leave.idFor(date, employeeId);
    if (seen.contains(id)) return null;
    lvSeen.add(pair);
    return Leave(id: id, employeeId: employeeId, date: date, createdAt: dateOk(x['createdAt']) ? x['createdAt'] as String : date);
  }, (e) => e.id);

  return SanitizeResult(
    AppState(
      sites: sites,
      siteReceipts: siteReceipts,
      employees: employees,
      attendance: attendance,
      leaves: leaves,
      payouts: payouts,
      expenses: expenses,
      supplierPayments: supplierPayments,
      estimates: estimates,
    ),
    dropped,
  );
}

/// web `validState`: the cheap structural check before sanitising.
bool validState(Object? o) {
  if (o is! Map) return false;
  if (o['version'] is! num) return false;
  for (final k in const ['sites', 'siteReceipts', 'employees', 'attendance', 'payouts']) {
    if (o[k] is! List) return false;
  }
  return true;
}
