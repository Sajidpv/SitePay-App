/// Supplier ledger (web `supplierLedger`, `suppliersDue`, `supDates`, `supDisplay`).
library;

import '../core/utils/collections.dart';
import '../core/utils/js_compat.dart';
import '../data/models/app_state.dart';
import '../data/models/money.dart';

/// Supplier key: trimmed, lower-cased name (same name in any case = one supplier).
String supKey(String? n) => jsTrim(n ?? '').toLowerCase();

/// `credit` | `cash` (web `expPay`).
String expPay(Expense? e) => (e != null && e.payMode == 'credit') ? 'credit' : 'cash';

class SupplierRow {
  const SupplierRow({
    required this.key,
    required this.name,
    required this.bought,
    required this.credit,
    required this.paid,
    required this.nBuy,
    required this.nPay,
    required this.still,
    required this.advance,
  });
  final String key;
  final String name;
  final double bought;
  final double credit;
  final double paid;
  final int nBuy;
  final int nPay;

  /// Still to pay (>= 0).
  final double still;

  /// Paid ahead (>= 0).
  final double advance;
}

class _Acc {
  _Acc(this.key, this.name);
  final String key;
  final String name;
  double bought = 0;
  double credit = 0;
  double paid = 0;
  int nBuy = 0;
  int nPay = 0;
}

/// Every supplier seen in expenses/payments (all time, all sites), biggest
/// "still to pay" first, then by name.
List<SupplierRow> supplierLedger(AppState state) {
  final m = <String, _Acc>{};
  _Acc? get(String name) {
    final k = supKey(name);
    if (k.isEmpty) return null;
    return m.putIfAbsent(k, () => _Acc(k, jsTrim(name)));
  }

  for (final e in state.expenses) {
    final s = get(e.supplier);
    if (s == null) continue;
    final a = num0(e.amount);
    s.bought += a;
    s.nBuy++;
    if (expPay(e) == 'credit') s.credit += a;
  }
  for (final p in state.supplierPayments) {
    final s = get(p.supplier);
    if (s == null) continue;
    s.paid += num0(p.amount);
    s.nPay++;
  }
  final rows = m.values.map((s) {
    final credit = r2(s.credit);
    final paid = r2(s.paid);
    final due = r2(credit - paid);
    return SupplierRow(
      key: s.key,
      name: s.name,
      bought: r2(s.bought),
      credit: credit,
      paid: paid,
      nBuy: s.nBuy,
      nPay: s.nPay,
      still: due > 0 ? due : 0,
      advance: -due > 0 ? -due : 0,
    );
  });
  return sortedStable(rows, (a, b) {
    final d = b.still - a.still;
    if (d != 0) return d < 0 ? -1 : 1;
    return jsLocaleCompare(a.name, b.name);
  });
}

class SuppliersDue {
  const SuppliersDue({
    required this.total,
    required this.totalCredit,
    required this.totalPaid,
    required this.advance,
    required this.list,
    required this.all,
  });

  /// Total still to pay (Home "Owe to shops").
  final double total;
  final double totalCredit;
  final double totalPaid;
  final double advance;

  /// Suppliers we owe (sorted, biggest first).
  final List<SupplierRow> list;
  final List<SupplierRow> all;
}

SuppliersDue suppliersDue(AppState state) {
  final all = supplierLedger(state);
  double sum(double Function(SupplierRow) f) => r2(all.fold<double>(0, (t, x) => t + f(x)));
  return SuppliersDue(
    total: sum((x) => x.still),
    totalCredit: sum((x) => x.credit),
    totalPaid: sum((x) => x.paid),
    advance: sum((x) => x.advance),
    list: all.where((x) => x.still > 0).toList(),
    all: all,
  );
}

/// Display only: oldest credit purchase still unpaid (payments clear the oldest
/// purchases first) and the latest purchase date.
({String oldest, String last}) supDates(AppState state, String key) {
  final buys = sortedStable(
    state.expenses.where((e) => supKey(e.supplier) == key && expPay(e) == 'credit'),
    (a, b) => a.date.compareTo(b.date),
  );
  var rem = state.supplierPayments.fold<double>(0, (s, p) => supKey(p.supplier) == key ? s + num0(p.amount) : s);
  var oldest = '';
  for (final e in buys) {
    final a = num0(e.amount);
    if (rem >= a) {
      rem = r2(rem - a);
      continue;
    }
    oldest = e.date;
    break;
  }
  final all = state.expenses.where((e) => supKey(e.supplier) == key).map((e) => e.date).toList()..sort();
  return (oldest: oldest, last: all.isNotEmpty ? all.last : '');
}

/// lower-case key -> first-seen name.
Map<String, String> supDisplay(AppState state) => {for (final x in supplierLedger(state)) x.key: x.name};
