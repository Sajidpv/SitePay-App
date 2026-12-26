/// Share / document data of the Pay feature: payment receipt, payment history
/// report, supplier statement. Pure Dart (no Flutter) so the Reports agent can
/// render PDFs from the same data the screens use.
///
/// Texts are identical to the web app (`receiptText`, `PayHistReport.text`,
/// `SupplierDetail.summary`). PDF rendering is NOT done here: the Reports
/// feature installs the three hooks in [PayDocHooks] (`// DOC-HOOK`); a
/// share bar shows its PDF button only when the matching hook is set.
library;

import 'package:equatable/equatable.dart';

import '../../core/l10n/l10n.dart';
import '../../core/utils/js_compat.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/number_format.dart';
import '../../data/models/app_state.dart';
import '../../domain/filters.dart';
import '../../domain/history.dart';
import '../../domain/reports.dart';
import '../../domain/suppliers.dart';
import '../../domain/wages.dart';

// ------------------------------------------------------------- hooks ----

/// Renders + shares/saves a PDF for [T]. Installed by the Reports feature.
typedef PayPdfHook<T> = Future<void> Function(T data);

/// DOC-HOOK: PDF rendering is implemented by the Reports agent. Until a hook
/// is installed the PDF button is hidden.
class PayDocHooks {
  PayDocHooks._();

  // DOC-HOOK receipt of one payment (always a clean white page, even in dark mode)
  static PayPdfHook<PaymentReceiptData>? receiptPdf;

  // DOC-HOOK payment history report (By type / By date)
  static PayPdfHook<PaymentHistoryReportData>? historyReportPdf;

  // DOC-HOOK supplier statement
  static PayPdfHook<SupplierStatementData>? supplierStatementPdf;

  /// Print variants (same documents, opened in the print dialog).
  static PayPdfHook<PaymentReceiptData>? receiptPrint;
  static PayPdfHook<PaymentHistoryReportData>? historyReportPrint;
  static PayPdfHook<SupplierStatementData>? supplierStatementPrint;
}

// ----------------------------------------------------------- receipt ----

/// One `label  value` line of the receipt table (web `PayReceipt`).
class ReceiptLine extends Equatable {
  const ReceiptLine(this.label, this.value, {this.warn = false});
  final String label;
  final String value;
  final bool warn;
  @override
  List<Object?> get props => [label, value, warn];
}

/// Everything needed to show / share / print the receipt of one payment.
class PaymentReceiptData {
  PaymentReceiptData({
    required this.row,
    required this.generatedOn,
    this.supStill,
    this.supAdvance,
    this.clientName = '',
    this.contractValue,
    this.contractBalanceAfter,
  });

  /// The history row (wage payout, supplier payment or client receipt).
  final HistRow row;

  /// `yyyy-MM-dd` of the day the receipt is produced (footer).
  final String generatedOn;

  /// Supplier rows: what is still to pay / paid ahead after this payment.
  final double? supStill;
  final double? supAdvance;

  /// Client receipts: the site's client and the contract figures after this
  /// receipt (null for normal sites).
  final String clientName;
  final double? contractValue;
  final double? contractBalanceAfter;

  HistKind get kind => row.kind;
  double get amount => row.amount;
  String get date => kind == HistKind.wage ? row.payout!.createdAt : row.date;
  String get note => row.note;
  String get partyName => row.name;

  static PaymentReceiptData fromRow(AppState state, HistRow x, {String? today}) {
    double? still, adv;
    if (x.kind == HistKind.sup) {
      final k = supKey(x.supplierPayment!.supplier);
      for (final y in supplierLedger(state)) {
        if (y.key == k) {
          still = y.still;
          adv = y.advance;
        }
      }
    }
    String client = '';
    double? cv, cb;
    if (x.kind == HistKind.recv) {
      final rc = x.receipt!;
      final site = state.siteById(rc.siteId);
      client = site?.clientName ?? '';
      if (site != null && site.isContract && (site.contractAmount ?? 0) > 0) {
        var paid = 0.0;
        for (final y in state.siteReceipts) {
          if (y.siteId != rc.siteId || y.isExtra) continue;
          paid += y.amount;
          if (y.id == rc.id) break;
        }
        cv = site.contractAmount;
        cb = r2(cv! - (rc.isExtra ? 0 : paid));
        if (rc.isExtra) {
          paid = 0;
          for (final y in state.siteReceipts) {
            if (y.siteId == rc.siteId && !y.isExtra) paid += y.amount;
          }
          cb = r2(cv - paid);
        }
      }
    }
    return PaymentReceiptData(row: x, generatedOn: today ?? todayStr(), supStill: still, supAdvance: adv, clientName: client, contractValue: cv, contractBalanceAfter: cb);
  }

  /// Heading of the type line: `Wages paid` / `Suppliers paid` / `Received · Contract`.
  String typeLabel() => switch (kind) {
    HistKind.wage => row.payout?.isBonusOnly ?? false ? t('Bonus') : t('Wages paid'),
    HistKind.sup => t('Suppliers paid'),
    HistKind.recv => '${t('Received')} · ${row.receipt!.kind == 'extra' ? t('Extra work') : t('Contract')}',
  };

  String partyLabel() => switch (kind) {
    HistKind.wage => t('Employee'),
    HistKind.sup => t('Supplier'),
    HistKind.recv => t('Site'),
  };

  String amountLabel() => kind == HistKind.recv ? t('Amount received') : t('Amount paid');

  /// The table of the receipt (same rows and order as the web PDF).
  List<ReceiptLine> lines() {
    final p = row.payout;
    final out = <ReceiptLine>[ReceiptLine(t('Date'), fmtDate(date)), ReceiptLine(t('Type'), typeLabel()), ReceiptLine(partyLabel(), partyName)];
    if (kind == HistKind.wage && p != null && !p.isBonusOnly) {
      out.add(ReceiptLine(t('Period'), '${fmtDate(p.from)} – ${fmtDate(p.to)} (${dayText(p.days)})'));
      if (p.due != p.total) out.add(ReceiptLine(t('Wages for the period'), inr(p.total)));
      out.add(ReceiptLine(t('Total due'), inr(p.due)));
      if (p.bonus > 0) out.add(ReceiptLine(t('Wages paid'), inr(p.amount)));
      out.add(
        ReceiptLine(
          p.carry > 0
              ? t('Balance left')
              : p.carry < 0
              ? t('Extra paid (advance)')
              : t('Balance'),
          p.carry == 0 ? t('Fully paid') : inr(p.carry.abs()),
          warn: p.carry > 0,
        ),
      );
    }
    if (p != null && p.bonus > 0) {
      out.add(ReceiptLine(t('Bonus'), inr(p.bonus)));
      if (p.bonusNote.isNotEmpty) out.add(ReceiptLine(t('Bonus note'), p.bonusNote));
    }
    if (kind == HistKind.sup && supStill != null) {
      final s = supStill!, a = supAdvance ?? 0;
      out.add(
        ReceiptLine(
          s > 0
              ? t('Still to pay now')
              : a > 0
              ? t('Advance paid')
              : t('Balance'),
          s > 0
              ? inr(s)
              : a > 0
              ? inr(a)
              : t('Settled ✓'),
          warn: s > 0,
        ),
      );
    }
    if (note.isNotEmpty) out.add(ReceiptLine(t('Note'), note));
    return out;
  }

  /// "Generated by SitePay · 20 Dec 2026"
  String footer() => '${t('Generated by SitePay')} · ${fmtDate(generatedOn)}';
}

/// Receipt text for Copy / WhatsApp (identical to the web `receiptText`).
String buildReceiptText(PaymentReceiptData d) => receiptText(d.row);

// ---------------------------------------------------- history report ----

/// `Wages` / `Supplier` / `Received` label of a history kind.
String histKindLabel(HistKind k) => switch (k) {
  HistKind.wage => t('Wages'),
  HistKind.sup => t('Supplier'),
  HistKind.recv => t('Received'),
};

/// `+₹500` / `−₹500` (web `rowSign`).
String histSign(HistRow x) => rowSign(x);

/// Balance cell of a wage row in the report (web `bal`).
String histBalanceText(HistRow x) {
  final c = x.payout!.carry;
  return c > 0
      ? t('Left {amt}', {'amt': inr(c)})
      : c < 0
      ? t('Extra {amt}', {'amt': inr(-c)})
      : '—';
}

/// Second line of a report row (web `detail`).
String histDetail(HistRow x) =>
    x.kind == HistKind.wage ? payoutDetail(x.payout!) : x.note;

/// One day of the By-date grouping.
class HistDayGroup {
  HistDayGroup(this.date, this.rows);
  final String date;
  final List<HistRow> rows;
}

/// The payment history report: filters + totals + rows, grouped By type or
/// By date. Used by the report screen, the text builder and the PDF hook.
class PaymentHistoryReportData {
  PaymentHistoryReportData({required this.result, required this.periodText, required this.filterText, required this.generatedOn, required this.by});

  final HistResult result;

  /// `20 Nov 2026 – 10 Dec 2026` or `All dates`.
  final String periodText;
  final String filterText;
  final String generatedOn;

  /// `type` | `date`
  final String by;

  List<HistRow> get rows => result.rows;
  double get wages => result.wages;
  double get sups => result.sups;
  double get recv => result.recv;
  double get net => result.net;

  /// Kinds that have rows (By-type sections), in web order.
  List<HistKind> get kinds => [
    for (final k in const [HistKind.wage, HistKind.sup, HistKind.recv])
      if (rows.any((x) => x.kind == k)) k,
  ];

  double totalOf(HistKind k) => switch (k) {
    HistKind.wage => wages,
    HistKind.sup => sups,
    HistKind.recv => recv,
  };

  List<HistRow> rowsOf(HistKind k) => [
    for (final x in rows)
      if (x.kind == k) x,
  ];

  /// Consecutive rows with the same date.
  List<HistDayGroup> get byDate {
    final m = <HistDayGroup>[];
    for (final x in rows) {
      if (m.isNotEmpty && m.last.date == x.date) {
        m.last.rows.add(x);
      } else {
        m.add(HistDayGroup(x.date, [x]));
      }
    }
    return m;
  }

  /// Net text with a real minus sign (`−₹500`).
  String get netText => '${net < 0 ? '−' : ''}${inr(net.abs())}';

  static PaymentHistoryReportData build(AppState state, Filters f, HistResult h, {String by = 'type', String? today}) {
    final td = today ?? todayStr();
    final r = periodRange(f, today: td);
    return PaymentHistoryReportData(result: h, periodText: rangeText(r), filterText: histFilterText(f, state), generatedOn: td, by: by);
  }
}

/// `20 Nov 2026 – 10 Dec 2026` or `All dates` (web `rangeText`).
String rangeText(DateRange r) => (r.hasFrom && r.hasTo) ? '${fmtDate(r.from)} – ${fmtDate(r.to)}' : t('All dates');

/// Filter summary of the payment history (web `histFilterText`).
String histFilterText(Filters f, AppState state) {
  final base = filterSummary(f.copyWith(status: 'all'), state, withPay: true);
  final ty = f.type != 'all'
      ? [
          t('Type: {v}', {'v': histTypeLabel(f.type)}),
        ]
      : <String>[];
  return [...ty, base].join(' · ');
}

/// `Wages` / `Supplier` / `Received` for the `type` filter value.
String histTypeLabel(String type) => switch (type) {
  'wage' => t('Wages'),
  'sup' => t('Supplier'),
  'recv' => t('Received'),
  _ => t('All'),
};

/// Max rows in the text version of the report (web `MAXL`).
const int historyReportMaxLines = 60;

/// Text of the history report for Copy / WhatsApp (identical to the web).
String buildHistoryReportText(PaymentHistoryReportData d) {
  String lineOf(HistRow x) => '${fmtDate(x.date)} · ${histKindLabel(x.kind)} · ${x.name} · ${rowSign(x)}';
  final lines = <String>[
    t('SitePay – Payment history'),
    d.periodText,
    d.filterText,
    t('Generated {date}', {'date': fmtDate(d.generatedOn)}),
    '',
    t('Wages paid {amt}', {'amt': inr(d.wages)}),
    t('Suppliers paid {amt}', {'amt': inr(d.sups)}),
    t('Received {amt}', {'amt': inr(d.recv)}),
    t('Net {amt}', {'amt': inr(d.net)}),
    '',
    ...d.rows.take(historyReportMaxLines).map(lineOf),
    if (d.rows.length > historyReportMaxLines) t('+ {n} more (see the PDF)', {'n': d.rows.length - historyReportMaxLines}),
  ];
  return lines.join('\n');
}

// ------------------------------------------------ supplier statement ----

/// Supplier ledger as a printable / shareable statement.
class SupplierStatementData {
  SupplierStatementData({required this.detail, required this.siteNames, required this.periodText, required this.filterText, required this.generatedOn});
  final SupplierDetailData detail;

  /// site id -> name (no entry = "No site").
  final Map<String, String> siteNames;
  final String periodText;
  final String filterText;
  final String generatedOn;

  SupplierRow get sup => detail.sup!;

  String siteOf(String? siteId) {
    if (siteId == null || siteId.isEmpty) return t('No site');
    return siteNames[siteId] ?? t('No site');
  }
}

/// "Still to pay ₹x" / "Advance paid ₹x" / "Nothing to pay".
String supplierOweText(SupplierRow s) => s.still > 0
    ? t('Still to pay {amt}', {'amt': inr(s.still)})
    : s.advance > 0
    ? t('Advance paid {amt}', {'amt': inr(s.advance)})
    : t('Nothing to pay');

/// Statement text (web `SupplierDetail.summary`).
String buildSupplierStatementText(SupplierStatementData d) {
  final s = d.sup;
  final lines = <String>[
    t('SitePay – Supplier statement: {name}', {'name': s.name}),
    d.filterText,
    t('Generated {date}', {'date': fmtDate(d.generatedOn)}),
    '',
    t('Bought on credit {credit}, Paid so far {paid}, {owe} (all time)', {'credit': inr(s.credit), 'paid': inr(s.paid), 'owe': supplierOweText(s)}),
    if (d.detail.buys.isNotEmpty) ...[
      '',
      t('Purchases:'),
      ...d.detail.buys.take(15).map((x) => '${fmtDate(x.date)} ${d.siteOf(x.siteId)} ${catLabel(x.category)} ${inr(x.amount)} ${expPay(x) == 'credit' ? t('Credit') : t('Cash')}'),
    ],
    if (d.detail.pays.isNotEmpty) ...['', t('Payments:'), ...d.detail.pays.take(15).map((x) => '${fmtDate(x.date)} ${inr(x.amount)}${x.note.isNotEmpty ? ' (${x.note})' : ''}')],
    '',
    t('Still to pay is all time.'),
  ];
  return lines.join('\n');
}

/// Percent of the credit that is paid (0..100) for progress bars.
double supplierPaidPercent(SupplierRow x) => x.credit > 0 ? (x.paid / x.credit * 100).clamp(0, 100).toDouble() : (x.paid > 0 ? 100 : 0);

/// Bump to keep `jsString` import used for number-to-text in labels.
String payNumText(num v) => jsString(v is double ? v : v.toDouble());
