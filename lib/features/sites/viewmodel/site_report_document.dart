import 'package:equatable/equatable.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/number_format.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/money.dart';
import '../../../data/models/site.dart';
import '../../../domain/figures.dart';
import '../../../domain/filters.dart';
import '../../../domain/reports.dart' as dom;
import '../../../domain/suppliers.dart';

class ReportReceiptRow extends Equatable {
  const ReportReceiptRow({required this.id, required this.date, required this.amount, required this.note, required this.extra});
  final String id;
  final String date;
  final double amount;
  final String note;
  final bool extra;
  @override
  List<Object?> get props => [id, date, amount, note, extra];
}

class ReportExpenseRow extends Equatable {
  const ReportExpenseRow({
    required this.id,
    required this.date,
    required this.category,
    required this.amount,
    required this.supplier,
    required this.credit,
    required this.billable,
    required this.note,
  });
  final String id;
  final String date;
  final String category;
  final double amount;
  final String supplier;
  final bool credit;
  final bool billable;
  final String note;
  @override
  List<Object?> get props => [id, date, category, amount, supplier, credit, billable, note];
}

class ReportLabourRow extends Equatable {
  const ReportLabourRow({required this.key, required this.label, required this.days, required this.total});
  final String key;
  final String label;
  final int days;
  final double total;
  @override
  List<Object?> get props => [key, label, days, total];
}

class ReportShopRow extends Equatable {
  const ReportShopRow({required this.key, required this.label, required this.bills, required this.total});
  final String key;
  final String label;
  final int bills;
  final double total;
  @override
  List<Object?> get props => [key, label, bills, total];
}

/// Everything the single-site report shows (and the PDF will print): plain
/// values only, already computed by `siteReport` / `siteFigures`.
///
/// `DOC-HOOK`: the Reports agent renders this model to PDF
/// (`SiteReportPdf.handler`); the on-screen report and the WhatsApp / Copy
/// text ([buildSiteReportText]) read the very same object.
class SiteReportDocument extends Equatable {
  const SiteReportDocument({
    required this.siteId,
    required this.siteName,
    required this.isContract,
    required this.status,
    required this.clientName,
    required this.siteKind,
    required this.periodText,
    required this.filterText,
    required this.generatedOn,
    required this.received,
    required this.labour,
    required this.wages,
    required this.allowances,
    required this.ot,
    this.bonus = 0,
    required this.expenses,
    required this.byCategory,
    required this.cost,
    required this.profit,
    required this.pending,
    required this.over,
    required this.profitIfCollected,
    this.contract,
    this.balance,
    this.receipts = const [],
    this.expenseRows = const [],
    this.workers = const [],
    this.workersDays = 0,
    this.workersTotal = 0,
    this.shops = const [],
    this.shopsTotal = 0,
    this.attendanceDays = 0,
  });

  final String siteId;
  final String siteName;
  final bool isContract;
  final String status;
  final String clientName;

  /// "Contract site" / "Normal site".
  final String siteKind;

  /// "Contract site · This month" (translated at build time).
  final String periodText;

  /// Filter summary without the site ("All staff · All time").
  final String filterText;
  final String generatedOn;
  final double received;
  final double labour;
  final double wages;
  final double allowances;
  final double ot;

  /// Bonuses booked on this site (part of [labour]).
  final double bonus;
  final double expenses;
  final Map<String, double> byCategory;
  final double cost;
  final double profit;
  final double pending;
  final double over;

  /// "Profit if everything is collected" (expected for the all-time contract view).
  final double profitIfCollected;
  final double? contract;
  final double? balance;
  final List<ReportReceiptRow> receipts;
  final List<ReportExpenseRow> expenseRows;
  final List<ReportLabourRow> workers;
  final int workersDays;
  final double workersTotal;
  final List<ReportShopRow> shops;
  final double shopsTotal;
  final int attendanceDays;

  bool get hasSpend => cost > 0;

  /// Build from the stored data through the domain (`siteReport`, full = single-site report).
  factory SiteReportDocument.build(AppState state, Site site, Filters f) {
    final r = periodRange(f);
    final d = dom.siteReport(state, site, f, r, full: true);
    final g = d.g;
    final showExp = g.contract != null && f.period == 'all' && f.empIds.isEmpty && f.status == 'all';
    final ft = filterSummary(f.copyWith(siteIds: const []), state, withCat: true).replaceFirst('All sites · ', '');
    final kind = site.isContract ? t('Contract site') : t('Normal site');
    return SiteReportDocument(
      siteId: site.id,
      siteName: site.name,
      isContract: site.isContract,
      status: site.effectiveStatus,
      clientName: site.clientName,
      siteKind: kind,
      periodText: '$kind · ${periodLabel(f)}',
      filterText: ft,
      generatedOn: todayStr(),
      received: g.received,
      labour: g.staff,
      wages: g.wages,
      allowances: g.allow,
      ot: g.ot,
      bonus: g.bonus,
      expenses: g.exp,
      byCategory: Map.unmodifiable(g.byCat),
      cost: g.cost,
      profit: g.profit,
      pending: g.pending,
      over: g.over,
      profitIfCollected: showExp ? (g.expected ?? g.collect) : g.collect,
      contract: g.contract,
      balance: g.balance,
      receipts: [for (final x in d.receipts) ReportReceiptRow(id: x.id, date: x.date, amount: x.amount, note: x.note, extra: x.isExtra)],
      expenseRows: [
        for (final x in d.exps)
          ReportExpenseRow(id: x.id, date: x.date, category: x.category, amount: x.amount, supplier: x.supplier, credit: expPay(x) == 'credit', billable: x.billable, note: x.note),
      ],
      workers: [for (final x in d.workers) ReportLabourRow(key: x.key, label: x.label, days: x.days, total: x.total)],
      workersDays: d.workersDays,
      workersTotal: d.workersTotal,
      shops: [for (final x in d.shops) ReportShopRow(key: x.key, label: x.label, bills: x.n, total: x.total)],
      shopsTotal: d.shopsTotal,
      attendanceDays: d.workersDays,
    );
  }

  @override
  List<Object?> get props => [
    siteId,
    siteName,
    isContract,
    status,
    clientName,
    siteKind,
    periodText,
    filterText,
    generatedOn,
    received,
    labour,
    wages,
    allowances,
    ot,
    bonus,
    expenses,
    byCategory,
    cost,
    profit,
    pending,
    over,
    profitIfCollected,
    contract,
    balance,
    receipts,
    expenseRows,
    workers,
    workersDays,
    workersTotal,
    shops,
    shopsTotal,
    attendanceDays,
  ];
}

String _dayText(int n) => n == 1 ? t('1 day') : t('{n} days', {'n': n});

/// The WhatsApp / Copy text of the single-site report (web `SiteReport` summary, `full` mode).
String buildSiteReportText(SiteReportDocument d) {
  final L = <String>[
    t('SitePay – Site profit / loss: {name}', {'name': d.siteName}),
    '${d.siteKind} · ${d.filterText}',
    t('Generated {date}', {'date': fmtDate(d.generatedOn)}),
    '',
    t('Received {amt}', {'amt': inr(d.received)}),
    t('Labour cost {amt} (Wages {wages}, Allowances {allow}, OT {ot})', {'amt': inr(d.labour), 'wages': inr(d.wages), 'allow': inr(d.allowances), 'ot': inr(d.ot)}),
    if (d.bonus > 0) t('Bonus {amt}', {'amt': inr(d.bonus)}),
    '${t('Expenses {amt}', {'amt': inr(d.expenses)})} (${ExpCat.keys.map((k) => '${catLabel(k)} ${inr(d.byCategory[k] ?? 0)}').join(', ')})',
    t('Total cost {amt}', {'amt': inr(d.cost)}),
    plText(d.profit),
    t('Pending to recover {amt}', {'amt': inr(d.pending)}) + (d.over > 0 ? ' (${t('Extra received {amt}', {'amt': inr(d.over)})})' : ''),
    t('Profit if everything is collected {amt}', {'amt': inr(d.profitIfCollected)}),
    if (d.contract != null) ...[
      t('Contract value (all time) {amt}', {'amt': inr(d.contract!)}),
      t('Balance to receive on contract (all time) {amt}', {'amt': inr(d.balance ?? 0)}),
    ],
    if (d.receipts.isNotEmpty) ...[
      '',
      t('Payments received:'),
      for (final x in d.receipts.take(12)) '${fmtDate(x.date)} ${inr(x.amount)}${x.extra ? ' [${t('extra')}]' : ''}${x.note.isNotEmpty ? ' (${x.note})' : ''}',
    ],
    if (d.expenseRows.isNotEmpty) ...[
      '',
      t('Expenses:'),
      for (final x in d.expenseRows.take(12))
        '${fmtDate(x.date)} ${catLabel(x.category)} ${inr(x.amount)}${x.supplier.isNotEmpty ? ' ${t('from {sup}', {'sup': x.supplier})}' : ''}'
            '${x.credit ? ' [${t('credit')}]' : ''}${x.billable ? ' [${t('recover')}]' : ''}${x.note.isNotEmpty ? ' (${x.note})' : ''}',
    ],
    if (d.workers.isNotEmpty) ...['', t('Labour:'), for (final x in d.workers) '${x.label}: ${_dayText(x.days)}, ${inr(x.total)}'],
    if (d.shops.isNotEmpty) ...['', t('Suppliers:'), for (final x in d.shops) '${x.label}: ${inr(x.total)}'],
    '',
    t('Cost = labour + recorded expenses.'),
  ];
  return L.join('\n');
}

/// DOC-HOOK: set by the Reports agent to render [SiteReportDocument] as a PDF
/// (return false when nothing was produced). Until then the PDF button tells
/// the user it is not available yet.
class SiteReportPdf {
  SiteReportPdf._();
  static Future<bool> Function(SiteReportDocument doc)? handler;

  /// Print dialog variant of [handler].
  static Future<bool> Function(SiteReportDocument doc)? printHandler;
}
