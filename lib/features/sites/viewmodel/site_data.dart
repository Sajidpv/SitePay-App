import 'package:equatable/equatable.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/js_compat.dart';
import '../../../core/utils/number_format.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/site.dart';
import '../../../domain/calc.dart';
import '../../../domain/figures.dart';
import '../../../domain/filters.dart';
import '../../../domain/suppliers.dart';

/// Whole-life money figures of one site, as shown on a card / the detail hero.
/// Computed ONLY through `siteFigures` (never re-implemented here).
class SiteMoney extends Equatable {
  const SiteMoney({
    required this.received,
    required this.contractReceived,
    required this.extraReceived,
    required this.labour,
    required this.wages,
    required this.allow,
    required this.ot,
    this.bonus = 0,
    required this.expenses,
    required this.expensesBilled,
    required this.byCat,
    required this.cost,
    required this.profit,
    required this.recover,
    required this.over,
    this.contract,
    this.balance,
    this.expected,
  });

  final double received;
  final double contractReceived;
  final double extraReceived;
  final double labour;
  final double wages;
  final double allow;
  final double ot;

  /// Bonuses booked on the site (part of [labour]).
  final double bonus;
  final double expenses;
  final double expensesBilled;
  final Map<String, double> byCat;

  /// labour + expenses.
  final double cost;
  final double profit;

  /// Still to recover from the client (>= 0) / paid back beyond that (>= 0).
  final double recover;
  final double over;
  final double? contract;
  final double? balance;
  final double? expected;

  bool get hasActivity => received > 0 || cost > 0;

  /// Percent of the contract amount received (contract sites).
  int get contractPct => (contract != null && contract! > 0) ? pctOf(contractReceived, contract!) : 0;

  static SiteMoney of(AppState s, Site site, {Books? books, Filters filters = const Filters(), DateRange range = DateRange.none}) {
    final b = books ?? Books(s);
    final g = siteFigures(s, b.calc, site, filters, range, b.siteSet);
    return SiteMoney(
      received: g.received,
      contractReceived: g.allContract,
      extraReceived: g.allExtra,
      labour: g.staff,
      wages: g.wages,
      allow: g.allow,
      ot: g.ot,
      bonus: g.bonus,
      expenses: g.exp,
      expensesBilled: g.expBill,
      byCat: Map.unmodifiable(g.byCat),
      cost: g.cost,
      profit: g.profit,
      recover: g.pending,
      over: g.over,
      contract: g.contract,
      balance: g.balance,
      expected: g.expected,
    );
  }

  @override
  List<Object?> get props => [
    received,
    contractReceived,
    extraReceived,
    labour,
    wages,
    allow,
    ot,
    bonus,
    expenses,
    expensesBilled,
    byCat,
    cost,
    profit,
    recover,
    over,
    contract,
    balance,
    expected,
  ];
}

/// What deleting a site removes (web `askDeleteSite` numbers). Computed once,
/// shown in the confirm dialog, executed by `repo.deleteSite`.
class SiteDeletePlan extends Equatable {
  const SiteDeletePlan({
    required this.siteId,
    required this.name,
    required this.receipts,
    required this.expenses,
    required this.attendance,
    required this.estimates,
    required this.creditCount,
    required this.creditAmount,
    required this.creditShops,
  });

  final String siteId;
  final String name;
  final int receipts;
  final int expenses;
  final int attendance;
  final int estimates;
  final int creditCount;
  final double creditAmount;
  final List<String> creditShops;

  factory SiteDeletePlan.of(AppState s, Site site) {
    final exp = s.expenses.where((e) => e.siteId == site.id).toList();
    final credit = exp.where((e) => expPay(e) == 'credit').toList();
    final names = <String>[];
    for (final e in credit) {
      if (!names.contains(e.supplier)) names.add(e.supplier);
    }
    return SiteDeletePlan(
      siteId: site.id,
      name: site.name,
      receipts: s.siteReceipts.where((r) => r.siteId == site.id).length,
      expenses: exp.length,
      attendance: s.attendance.where((a) => a.siteId == site.id).length,
      estimates: s.estimates.where((e) => e.siteId == site.id).length,
      creditCount: credit.length,
      creditAmount: r2(credit.fold<double>(0, (sum, x) => sum + x.amount)),
      creditShops: names,
    );
  }

  @override
  List<Object?> get props => [siteId, name, receipts, expenses, attendance, estimates, creditCount, creditAmount, creditShops];

  /// The paragraphs of the confirm dialog (first = main sentence).
  List<String> get lines => [
    t('"{name}" will be deleted together with its payments received ({a}) and expenses ({b}).', {'name': name, 'a': receipts, 'b': expenses}),
    if (creditCount > 0)
      creditShops.length == 1
          ? t('Credit purchases ({n}, {amt}) from {names} go too, so what you owe that shop goes down.', {
              'n': creditCount,
              'amt': inr(creditAmount),
              'names': creditShops.join(', '),
            })
          : t('Credit purchases ({n}, {amt}) from {names} go too, so what you owe those shops goes down.', {
              'n': creditCount,
              'amt': inr(creditAmount),
              'names': creditShops.join(', '),
            }),
    if (estimates > 0) estimates == 1 ? t('Its 1 saved estimate is deleted too.') : t('Its {n} saved estimates are deleted too.', {'n': estimates}),
    t('Attendance records ({n}) stay but are no longer linked to a site. This cannot be undone. Consider marking the site Completed or Cancelled instead.', {'n': attendance}),
  ];
}

/// Placeholder status prompt (web `STATUS_PROMPT`).
String statusPrompt(String status) => switch (status) {
  SiteStatus.onhold => t('Why is it on hold? When will it resume?'),
  SiteStatus.completed => t('Closing note (optional)'),
  SiteStatus.cancelled => t('Why was it dropped?'),
  _ => t('Note (optional)'),
};

String statusLabel(String status) => t(SiteStatus.labelEn[status] ?? 'Active');

/// Sub line of a site in pickers: "Contract · On hold".
String siteTypeLabel(Site s) => t(s.isContract ? 'Contract' : 'Normal');

String expenseCatLabel(String c) => catLabel(c);

/// Site name for pickers: closed sites show their status (web `siteTag`).
String siteTag(Site s) => s.isOpen ? s.name : '${s.name} · ${statusLabel(s.effectiveStatus)}';

/// A number as the web `String(n)` writes it into a form field (25000, 1234.5).
String plainNum(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
