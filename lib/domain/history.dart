/// Payment history list (wages, supplier payments, money received), its
/// filters and totals (web `histRows`, `receiptText`).
library;

import '../core/l10n/l10n.dart';
import '../core/utils/collections.dart';
import '../core/utils/js_compat.dart';
import '../core/utils/number_format.dart';
import '../data/models/app_state.dart';
import '../data/models/employee.dart';
import '../data/models/money.dart';
import '../data/models/payout.dart';
import 'calc.dart';
import 'filters.dart';
import 'suppliers.dart';
import 'wages.dart';

enum HistKind { wage, sup, recv }

class HistRow {
  HistRow({
    required this.id,
    required this.kind,
    required this.date,
    required this.amount,
    required this.name,
    required this.ord,
    this.payout,
    this.supplierPayment,
    this.receipt,
    this.emp,
  });
  final String id;
  final HistKind kind;
  final String date;
  final double amount;

  /// Employee / supplier / site name.
  final String name;
  final int ord;
  final Payout? payout;
  final SupplierPayment? supplierPayment;
  final SiteReceipt? receipt;
  final Employee? emp;

  String get note => supplierPayment?.note ?? receipt?.note ?? '';
}

class HistResult {
  const HistResult({required this.rows, required this.wages, required this.sups, required this.recv, required this.net});
  final List<HistRow> rows;
  final double wages;
  final double sups;
  final double recv;
  final double net;
}

/// Every money payment in one list, newest first. [f] is the `phist` filter
/// (`f.type`: all|wage|sup|recv).
HistResult histRows(AppState state, Filters f, {String? today}) {
  final books = Books(state);
  final r = periodRange(f, today: today);
  final siteSet = books.siteSet;
  final siteName = {for (final s in state.sites) s.id: s.name};
  final dn = supDisplay(state);
  final q = jsTrim(f.q).toLowerCase();
  final type = f.type;
  final hasEmp = f.empIds.isNotEmpty, hasSite = f.siteIds.isNotEmpty;
  final sk = f.supKeys;
  final hasSup = sk.isNotEmpty;
  final byPayout = payoutsBySite(state, f);
  final rows = <HistRow>[];
  var ord = 0;
  bool qOk(List<Object?> parts) => q.isEmpty || parts.any((x) => jsString(x ?? '').toLowerCase().contains(q));
  if ((type == 'all' || type == 'wage') && !hasSup) {
    for (final p in state.payouts) {
      ord++;
      if (!r.contains(p.createdAt)) continue;
      if (hasEmp && !f.empIds.contains(p.employeeId)) continue;
      if (!payoutSiteOk(p, f, siteSet, byPayout)) continue;
      final emp = books.empMap[p.employeeId];
      final name = emp != null ? emp.name : t('Unknown');
      final amount = payAmt(p);
      if (!qOk([name, amount, inr(amount), p.bonusNote])) continue;
      rows.add(HistRow(id: 'w${p.id}', kind: HistKind.wage, date: p.createdAt, amount: amount, name: name, payout: p, emp: emp, ord: ord));
    }
  }
  if ((type == 'all' || type == 'sup') && !hasEmp && !hasSite) {
    for (final p in state.supplierPayments) {
      ord++;
      if (!r.contains(p.date)) continue;
      if (hasSup && !sk.contains(supKey(p.supplier))) continue;
      final name = dn[supKey(p.supplier)] ?? p.supplier;
      final amount = num0(p.amount);
      if (!qOk([name, p.note, amount, inr(amount)])) continue;
      rows.add(HistRow(id: 's${p.id}', kind: HistKind.sup, date: p.date, amount: amount, name: name, supplierPayment: p, ord: ord));
    }
  }
  if ((type == 'all' || type == 'recv') && !hasEmp && !hasSup) {
    for (final x in state.siteReceipts) {
      ord++;
      if (!r.contains(x.date)) continue;
      if (hasSite && !siteOk(x.siteId, f, siteSet)) continue;
      final sn = siteName[x.siteId];
      final name = (sn != null && sn.isNotEmpty) ? sn : t('No site');
      final amount = num0(x.amount);
      if (!qOk([name, x.note, amount, inr(amount)])) continue;
      rows.add(HistRow(id: 'r${x.id}', kind: HistKind.recv, date: x.date, amount: amount, name: name, receipt: x, ord: ord));
    }
  }
  final sorted = sortedStable(rows, (a, b) {
    final c = b.date.compareTo(a.date);
    return c != 0 ? c : b.ord - a.ord;
  });
  double sum(HistKind k) => r2(sorted.fold<double>(0, (s, x) => x.kind == k ? s + x.amount : s));
  final wages = sum(HistKind.wage), sups = sum(HistKind.sup), recv = sum(HistKind.recv);
  return HistResult(rows: sorted, wages: wages, sups: sups, recv: recv, net: r2(recv - wages - sups));
}

/// `+₹500` for received, `−₹500` (U+2212) for money paid out.
String rowSign(HistRow x) => '${x.kind == HistKind.recv ? '+' : '−'}${inr(x.amount)}';

/// Receipt-style text for one payment (copy / WhatsApp).
String receiptText(HistRow x) {
  final lines = <String>[];
  if (x.kind == HistKind.wage) {
    final p = x.payout!;
    lines.addAll([
      t('SitePay – Payment receipt'),
      t('Employee: {name}', {'name': x.name}),
      t('Paid on: {date}', {'date': fmtDate(p.createdAt)}),
      if (!p.isBonusOnly) t('Period: {from} – {to} ({days})', {'from': fmtDate(p.from), 'to': fmtDate(p.to), 'days': dayText(p.days)}),
    ]);
    if (!p.isBonusOnly) {
      if (p.due != p.total) lines.add(t('Wages for the period: {amt}', {'amt': inr(p.total)}));
      lines.add(t('Total due: {amt}', {'amt': inr(p.due)}));
      if (p.bonus > 0) lines.add(t('Wages paid {amt}', {'amt': inr(p.amount)}));
    }
    if (p.bonus > 0) lines.add(bonusText(p));
    lines.add(t('Amount paid: {amt}', {'amt': inr(x.amount)}));
    if (!p.isBonusOnly) {
      lines.add(p.carry > 0
          ? t('Balance left: {amt}', {'amt': inr(p.carry)})
          : p.carry < 0
              ? t('Extra paid (advance): {amt}', {'amt': inr(-p.carry)})
              : t('Fully paid'));
    }
  } else if (x.kind == HistKind.sup) {
    lines.addAll([
      t('SitePay – Payment receipt'),
      t('Supplier: {name}', {'name': x.name}),
      t('Paid on: {date}', {'date': fmtDate(x.date)}),
      t('Amount paid: {amt}', {'amt': inr(x.amount)}),
    ]);
    if (x.note.isNotEmpty) lines.add(t('Note: {note}', {'note': x.note}));
  } else {
    lines.addAll([
      t('SitePay – Payment received'),
      t('Site: {name}', {'name': x.name}),
      t('Received on: {date}', {'date': fmtDate(x.date)}),
      t('Amount received: {amt}', {'amt': inr(x.amount)}),
    ]);
    if (x.note.isNotEmpty) lines.add(t('Note: {note}', {'note': x.note}));
  }
  return lines.join('\n');
}
