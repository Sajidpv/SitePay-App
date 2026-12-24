/// Data of the Reports tab: one class per section, computed from the domain
/// aggregates (`workReport`, `expensesReport`, `overallFigures`, `weeklyReport`,
/// `suppliersDue` …). Nothing is re-implemented here: this only picks, sorts and
/// labels, exactly like the web `Reports` screen.
library;

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/collections.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/js_compat.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/site.dart';
import '../../../domain/calc.dart';
import '../../../domain/figures.dart';
import '../../../domain/filters.dart';
import '../../../domain/reports.dart';
import '../../../domain/suppliers.dart';

/// The six sections of the Reports tab.
enum ReportSection {
  overview('overview', 'Overview'),
  labour('labour', 'Labour'),
  materials('expenses', 'Materials & costs'),
  suppliers('suppliers', 'Suppliers'),
  profitLoss('sites', 'Profit / Loss'),
  weekly('weekly', 'Weekly');

  const ReportSection(this.slug, this.label);

  /// URL segment (`/reports/labour`).
  final String slug;

  /// English i18n key of the chip label.
  final String label;

  /// Slug (or an alias) → section; `null` = unknown (404).
  static ReportSection? fromSlug(String? s) {
    final k = (s ?? '').trim().toLowerCase();
    if (k.isEmpty) return ReportSection.overview;
    return switch (k) {
      'overview' => ReportSection.overview,
      'labour' || 'labor' || 'work' || 'wages' => ReportSection.labour,
      'expenses' || 'materials' || 'costs' || 'materials-costs' => ReportSection.materials,
      'suppliers' || 'supplier' || 'shops' => ReportSection.suppliers,
      'sites' || 'profit-loss' || 'profit' || 'pl' => ReportSection.profitLoss,
      'weekly' || 'week' => ReportSection.weekly,
      _ => null,
    };
  }
}

/// Everything that selects what a section shows.
class ReportQuery {
  const ReportQuery({required this.section, required this.filters, this.workGroup = 'emp', this.expGroup = 'cat', this.sort = 'worst', this.today});
  final ReportSection section;
  final Filters filters;

  /// Labour: `emp` | `site` | `day`.
  final String workGroup;

  /// Materials: `cat` | `site` | `month` | `supplier`.
  final String expGroup;

  /// Overview: `worst` | `best` | `name`.
  final String sort;
  final String? today;
}

sealed class ReportData {
  const ReportData({required this.title, required this.period, required this.filterText});

  /// Report heading (`Overview – all sites`).
  final String title;

  /// `This month` / `Balances: all time`.
  final String period;
  final String filterText;

  /// `true` when the section has nothing to show at all ("Nothing to show yet").
  bool get isEmpty;

  /// `true` when data exists but the filters match nothing.
  bool get noMatch;
}

class OverviewReport extends ReportData {
  const OverviewReport({required super.title, required super.period, required super.filterText, required this.figures, required this.rows, required this.noData, required this.hasUnassigned});
  final OverallFigures figures;

  /// Sites in the chosen sort order.
  final List<SiteFigures> rows;
  final bool noData;
  final bool hasUnassigned;

  @override
  bool get isEmpty => noData;
  @override
  bool get noMatch => !noData && rows.isEmpty && !hasUnassigned && figures.received == 0 && figures.spent == 0;

  /// `2 active, 1 completed` (web `statusCountText`).
  String get statusCounts => [
    for (final k in SiteStatus.all)
      if ((figures.counts[k] ?? 0) > 0) '${figures.counts[k]} ${t(SiteStatus.labelEn[k]!).toLowerCase()}',
  ].join(', ');

  /// `3 (2 active, 1 completed)` or `0`.
  String get sitesText => figures.rows.isNotEmpty ? '${figures.rows.length} ($statusCounts)' : '0';
}

class LabourReport extends ReportData {
  const LabourReport({required super.title, required super.period, required super.filterText, required this.data, required this.group});
  final WorkReportData data;
  final String group;
  @override
  bool get isEmpty => false;
  @override
  bool get noMatch => data.count == 0;
}

class MaterialsReport extends ReportData {
  const MaterialsReport({required super.title, required super.period, required super.filterText, required this.data, required this.group, required this.anyExpenses});
  final ExpensesReportData data;
  final String group;
  final bool anyExpenses;
  @override
  bool get isEmpty => !anyExpenses;
  @override
  bool get noMatch => anyExpenses && data.count == 0;
}

class SuppliersReport extends ReportData {
  const SuppliersReport({required super.title, required super.period, required super.filterText, required this.data});
  final SuppliersDue data;
  @override
  bool get isEmpty => data.all.isEmpty;
  @override
  bool get noMatch => false;
}

class ProfitLossReport extends ReportData {
  const ProfitLossReport({
    required super.title,
    required super.period,
    required super.filterText,
    required this.rows,
    required this.unStaff,
    required this.unExp,
    required this.showUnassigned,
    required this.received,
    required this.staff,
    required this.exp,
    required this.recover,
    required this.cost,
    required this.profit,
    required this.anySites,
  });
  final List<SiteFigures> rows;
  final double unStaff;
  final double unExp;
  final bool showUnassigned;
  final double received;
  final double staff;
  final double exp;
  final double recover;
  final double cost;
  final double profit;
  final bool anySites;

  bool get hasUnassigned => showUnassigned && (unStaff > 0 || unExp > 0);

  /// Largest bar of the Received-vs-Cost chart.
  double get maxBar => rows.fold<double>(1, (m, x) => [m, x.received, x.cost].reduce((a, b) => a > b ? a : b));

  @override
  bool get isEmpty => !anySites && !hasUnassigned;
  @override
  bool get noMatch => anySites && rows.isEmpty && !hasUnassigned;
}

class WeeklyReport extends ReportData {
  const WeeklyReport({required super.title, required super.period, required super.filterText, required this.weeks});
  final List<WeekRow> weeks;
  @override
  bool get isEmpty => false;
  @override
  bool get noMatch => false;
}

/// Outcome of [computeReport].
class ReportResult {
  const ReportResult({required this.range, required this.rangeValid, this.data});
  final DateRange range;

  /// `false` = custom range with a missing / reversed date (shows the error text instead).
  final bool rangeValid;
  final ReportData? data;
}

String _groupLabel(String g) => switch (g) {
  'emp' => t('Employee'),
  'site' => t('Site'),
  'day' => t('Day'),
  'cat' => t('Category'),
  'month' => t('Month'),
  'supplier' => t('Supplier'),
  _ => g,
};

/// Labour group label (`Employee` | `Site` | `Day`).
String labourGroupLabel(String g) => _groupLabel(g);

/// Materials group label (`Category` | `Site` | `Month` | `Supplier`).
String materialsGroupLabel(String g) => _groupLabel(g);

/// Computes the data of [q.section]. [state] and the filters are the only
/// inputs; the clock is [ReportQuery.today] (tests) or the app clock.
ReportResult computeReport(AppState state, ReportQuery q) {
  final f = q.filters;
  final today = q.today ?? todayStr();
  final r = periodRange(f, today: today);
  final valid = r.valid;
  if (!valid && q.section != ReportSection.weekly) return ReportResult(range: r, rangeValid: false);
  final books = Books(state);
  final siteSet = books.siteSet;
  switch (q.section) {
    case ReportSection.overview:
      final fo = f.copyWith(empIds: const [], catIds: const [], payBy: 'all', supKeys: const []);
      final d = overallFigures(state, books.calc, fo, r, siteSet);
      final rows = [...d.rows];
      int byName(SiteFigures a, SiteFigures b) => jsLocaleCompare(a.site.name, b.site.name);
      final sorted = switch (q.sort) {
        'best' => sortedStable(rows, (a, b) {
          final c = cmpNum(b.profit, a.profit);
          return c != 0 ? c : byName(a, b);
        }),
        'name' => sortedStable(rows, byName),
        _ => sortedStable(rows, (a, b) {
          final c = cmpNum(a.profit, b.profit);
          return c != 0 ? c : byName(a, b);
        }),
      };
      final noData = state.sites.length + state.attendance.length + state.expenses.length + state.siteReceipts.length == 0;
      return ReportResult(
        range: r,
        rangeValid: true,
        data: OverviewReport(
          title: t('Overview – all sites'),
          period: periodLabel(f),
          filterText: filterSummary(fo, state),
          figures: d,
          rows: sorted,
          noData: noData,
          hasUnassigned: d.showUn && (d.unStaff > 0 || d.unExp > 0),
        ),
      );
    case ReportSection.labour:
      final d = workReport(state, f, r, q.workGroup);
      return ReportResult(
        range: r,
        rangeValid: true,
        data: LabourReport(
          title: t('Wages'),
          period: periodLabel(f),
          filterText: '${filterSummary(f, state)} · ${t('Grouped by {g}', {'g': _groupLabel(q.workGroup)})}',
          data: d,
          group: q.workGroup,
        ),
      );
    case ReportSection.materials:
      final d = expensesReport(state, f, r, q.expGroup);
      return ReportResult(
        range: r,
        rangeValid: true,
        data: MaterialsReport(
          title: t('Expenses'),
          period: periodLabel(f),
          filterText: '${filterSummary(f, state, withCat: true, withPay: true)} · ${t('Grouped by {g}', {'g': _groupLabel(q.expGroup)})}',
          data: d,
          group: q.expGroup,
          anyExpenses: state.expenses.isNotEmpty,
        ),
      );
    case ReportSection.suppliers:
      return ReportResult(
        range: r,
        rangeValid: true,
        data: SuppliersReport(title: t('Suppliers'), period: t('Balances: all time'), filterText: '', data: suppliersDue(state)),
      );
    case ReportSection.profitLoss:
      final o = overallFigures(state, books.calc, f, r, siteSet);
      final rows = o.rows;
      final un = o.unStaff, unExp = o.unExp;
      final received = r2(rows.fold<double>(0, (s, x) => s + x.received));
      final staff = r2(rows.fold<double>(0, (s, x) => s + x.staff) + un);
      final exp = r2(rows.fold<double>(0, (s, x) => s + x.exp) + unExp);
      final recover = r2(rows.fold<double>(0, (s, x) => s + x.pending));
      final cost = r2(staff + exp);
      return ReportResult(
        range: r,
        rangeValid: true,
        data: ProfitLossReport(
          title: t('All sites – Profit / Loss'),
          period: periodLabel(f),
          filterText: filterSummary(f, state, withCat: true),
          rows: rows,
          unStaff: un,
          unExp: unExp,
          showUnassigned: o.showUn,
          received: received,
          staff: staff,
          exp: exp,
          recover: recover,
          cost: cost,
          profit: r2(received - cost),
          anySites: state.sites.isNotEmpty,
        ),
      );
    case ReportSection.weekly:
      final fw = f.copyWith(period: 'all', from: '', to: '', status: 'all');
      final s0 = filterSummary(fw, state);
      final ft = s0.contains(t('All time')) ? s0.replaceFirst(t('All time'), t('Last 8 weeks')) : '${t('Last 8 weeks')} · $s0';
      return ReportResult(
        range: r,
        rangeValid: valid,
        data: WeeklyReport(title: t('Weekly summary'), period: t('Last 8 weeks'), filterText: ft, weeks: weeklyReport(state, f, today: today)),
      );
  }
}
