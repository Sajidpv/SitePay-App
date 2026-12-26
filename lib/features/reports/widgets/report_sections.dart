import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/fit_segmented.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/site.dart';
import '../../../domain/figures.dart';
import '../../../domain/suppliers.dart';
import '../../../domain/wages.dart';
import '../../pay/viewmodel/filter_cubit.dart';
import '../../pay/widgets/pay_bits.dart';
import '../../sites/widgets/progress_bar.dart';
import '../viewmodel/report_models.dart';
import '../viewmodel/report_texts.dart' show shortDate;
import '../viewmodel/reports_cubit.dart';
import 'report_bits.dart';

PillTone _statusTone(String s) => switch (s) {
  SiteStatus.active => PillTone.ok,
  SiteStatus.onhold => PillTone.warn,
  SiteStatus.completed => PillTone.info,
  _ => PillTone.cancelled,
};

MoneyTone _balTone(double b) => b <= 0 ? MoneyTone.income : MoneyTone.danger;
String _bal(double b) => b == 0
    ? t('Paid ✓')
    : b < 0
    ? t('Extra {amt}', {'amt': inr(-b)})
    : inr(b);

Widget _gap([double h = Space.lg]) => SizedBox(height: h);

Widget _heading(BuildContext context, String text, {IconData? icon}) => Padding(
  padding: const EdgeInsets.only(bottom: Space.sm),
  child: SectionHeader(title: text, icon: icon),
);

Widget _note(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.only(top: Space.sm),
  child: Text(text, style: Theme.of(context).textTheme.bodySmall),
);

/// Section body for [data] (no filters / share row).
class ReportBody extends StatelessWidget {
  const ReportBody({super.key, required this.state});
  final ReportsState state;

  @override
  Widget build(BuildContext context) {
    final d = state.data;
    if (!state.rangeValid || d == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline_rounded, size: 20, color: context.sp.danger),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(
                key: const ValueKey('bad-range'),
                context.t('Pick a valid date range: both dates are needed and "from" must not be after "to".'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.sp.danger, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    }
    final filters = context.read<FilterCubit>();
    if (d.isEmpty) return _EmptySection(d);
    if (d.noMatch) return NoMatchBox(onClear: filters.clearAll);
    return switch (d) {
      OverviewReport() => OverviewView(d, sort: state.sort),
      LabourReport() => LabourView(d),
      MaterialsReport() => MaterialsView(d),
      SuppliersReport() => SuppliersView(d),
      ProfitLossReport() => ProfitLossView(d),
      WeeklyReport() => WeeklyView(d),
    };
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection(this.d);
  final ReportData d;

  @override
  Widget build(BuildContext context) {
    final (icon, msg) = switch (d) {
      OverviewReport() => (Icons.insights_rounded, context.t('Nothing to show yet. Add a site, mark attendance or add an expense and this page fills up.')),
      MaterialsReport() => (Icons.receipt_long_rounded, context.t('No expenses yet.')),
      SuppliersReport() => (Icons.storefront_rounded, context.t('No suppliers yet. Add a shop / supplier name when you record an expense, and choose Credit if you will pay later.')),
      ProfitLossReport() => (Icons.apartment_rounded, context.t('No sites yet.')),
      _ => (Icons.inbox_rounded, context.t('Nothing matches these filters')),
    };
    return EmptyState(key: const ValueKey('report-empty'), icon: icon, message: msg);
  }
}

// ------------------------------------------------------------------ overview --

class OverviewView extends StatelessWidget {
  const OverviewView(this.d, {super.key, required this.sort});
  final OverviewReport d;
  final String sort;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final o = d.figures;
    final cubit = context.read<ReportsCubit>();
    final slices = [for (final s in costSlices(o.labour, o.byCat)) ChartSlice(s.label, s.value, Color(s.color))];
    return StaggeredColumn(
      spacing: 0,
      children: [
        ReportHeader(title: d.title, period: d.period, filterText: d.filterText),
        _gap(Space.md),
        StatGrid(
          tiles: [
            StatItem(context.t('Sites'), 0, text: d.sitesText, keyName: 'ov-sites'),
            StatItem(context.t('Money received'), o.received, tone: MoneyTone.income, keyName: 'ov-received'),
            StatItem(context.t('Money spent'), o.spent, keyName: 'ov-spent'),
            StatItem(o.profit >= 0 ? context.t('Profit') : context.t('Loss'), o.profit.abs(), tone: o.profit >= 0 ? MoneyTone.income : MoneyTone.danger, keyName: 'ov-profit'),
            StatItem(context.t('Labour'), o.labour),
            StatItem(context.t('Materials'), o.materials),
            StatItem(context.t('Other costs'), o.other),
            StatItem(context.t('Still to receive'), o.stillRecv),
            StatItem(context.t('To collect from client'), o.collect, tone: o.collect > 0 ? MoneyTone.warn : MoneyTone.normal, onTap: o.collect > 0 ? () => context.go(Routes.reportSection('expenses')) : null),
            StatItem(context.t('Wages to pay'), o.wages, tone: o.wages > 0 ? MoneyTone.warn : MoneyTone.normal, onTap: o.wages > 0 ? () => context.go(Routes.pay) : null),
            StatItem(context.t('Owe to shops'), o.owe, tone: o.owe > 0 ? MoneyTone.warn : MoneyTone.normal, onTap: o.owe > 0 ? () => context.go(Routes.reportSection('suppliers')) : null),
          ],
        ),
        _gap(Space.xl),
        _heading(context, context.t('Where the money went'), icon: Icons.donut_large_rounded),
        if (o.spent > 0)
          DonutChart(slices: slices, total: o.spent, semanticLabel: context.t('Where the money went'))
        else
          Text(context.t('No money spent in this period.'), style: tt.bodyMedium),
        _gap(Space.xl),
        _heading(context, context.t('All sites at a glance'), icon: Icons.apartment_rounded),
        Row(
          children: [
            Flexible(child: Text(context.t('Sort sites'), style: tt.bodySmall)),
          ],
        ),
        const SizedBox(height: Space.xs),
        FitSegmented<String>(
          semanticLabel: context.t('Sort sites'),
          keyPrefix: 'ov-sort',
          value: sort,
          options: [('worst', context.t('Worst first')), ('best', context.t('Best first')), ('name', context.t('Name'))],
          onChanged: cubit.setSort,
        ),
        _gap(Space.md),
        if (d.rows.isEmpty) Text(context.t('No sites match.'), style: tt.bodyMedium),
        for (final x in d.rows)
          MetricRow(
            rowKey: ValueKey('ov-site-${x.site.id}'),
            title: x.site.name,
            trailing: Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              alignment: WrapAlignment.end,
              children: [
                StatusBadge(context.t(SiteStatus.labelEn[x.site.effectiveStatus]!), tone: _statusTone(x.site.effectiveStatus)),
                PlPill(text: x.profit >= 0 ? context.t('profit {amt}', {'amt': inr(x.profit.abs())}) : context.t('loss {amt}', {'amt': inr(x.profit.abs())}), profit: x.profit >= 0),
              ],
            ),
            metrics: [Metric(context.t('Received'), inr(x.received), tone: MoneyTone.income), Metric(context.t('Spent'), inr(x.cost))],
            footer: x.site.isContract && (x.contract ?? 0) > 0
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.t('{p}% of contract received', {'p': pctOf(x.allContract, x.contract!)}), style: tt.bodySmall),
                      const SizedBox(height: 4),
                      ProgressBar(fraction: x.contract! > 0 ? x.allContract / x.contract! : 0, semanticLabel: context.t('{p}% of contract received', {'p': pctOf(x.allContract, x.contract!)})),
                    ],
                  )
                : null,
            onTap: () => context.push(Routes.siteReport(x.site.id)),
          ),
        if (d.hasUnassigned)
          MetricRow(rowKey: const ValueKey('ov-unassigned'), title: context.t('Not assigned to a site'), metrics: [Metric(context.t('Spent'), inr(o.unStaff + o.unExp), bold: true)]),
        _note(context, context.t('Money spent = labour (wages, allowances, overtime) + materials and other costs. Still to receive, To collect and Owe to shops are all-time figures.')),
        _note(context, context.t('Tap a site to open its Profit / Loss report.')),
        Container(height: 0, color: c.bg),
      ],
    );
  }
}

// -------------------------------------------------------------------- labour --

class LabourView extends StatelessWidget {
  const LabourView(this.d, {super.key});
  final LabourReport d;

  @override
  Widget build(BuildContext context) {
    final w = d.data;
    final cubit = context.read<ReportsCubit>();
    final g = labourGroupLabel(d.group);
    final cmax = w.chart.fold<double>(0, (m, x) => x.value > m ? x.value : m);
    return StaggeredColumn(
      spacing: 0,
      children: [
        ReportHeader(title: d.title, period: d.period, filterText: d.filterText),
        _gap(Space.md),
        StatGrid(
          tiles: [
            StatItem(context.t('Total'), w.tot.total, keyName: 'lab-total'),
            StatItem(context.t('Paid'), w.tot.paid, tone: MoneyTone.income, keyName: 'lab-paid'),
            StatItem(context.t('Balance'), w.tot.balance.abs(), text: _bal(w.tot.balance), tone: _balTone(w.tot.balance), keyName: 'lab-balance'),
            StatItem(context.t('Employees fully paid'), 0, text: context.t('{n} of {m}', {'n': w.nFull, 'm': w.nEmps}), keyName: 'lab-full'),
          ],
        ),
        _gap(Space.xl),
        _heading(context, g, icon: Icons.groups_rounded),
        for (final x in w.rows)
          MetricRow(
            rowKey: ValueKey('lab-row-${x.key}'),
            title: x.label,
            trailing: Text(_bal(x.balance), style: Theme.of(context).textTheme.labelLarge?.copyWith(color: MoneyText.colorFor(context.sp, _balTone(x.balance)), fontWeight: FontWeight.w800)),
            subtitle: dayText(x.days),
            metrics: [
              Metric(context.t('Wages'), inr(x.wages)),
              Metric(context.t('Allow.'), inr(x.allow)),
              Metric(context.t('OT'), inr(x.ot)),
              if (x.bonus > 0) Metric(context.t('Bonus'), inr(x.bonus)),
              Metric(context.t('Total'), inr(x.total), bold: true),
              Metric(context.t('Paid'), inr(x.paid), tone: MoneyTone.income),
            ],
            onTap: () => cubit.drillLabour(x),
          ),
        MetricRow(
          rowKey: const ValueKey('lab-total-row'),
          emphasize: true,
          title: context.t('Total'),
          subtitle: dayText(w.tot.days),
          trailing: Text(_bal(w.tot.balance), style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
          metrics: [
            Metric(context.t('Wages'), inr(w.tot.wages)),
            Metric(context.t('Allow.'), inr(w.tot.allow)),
            Metric(context.t('OT'), inr(w.tot.ot)),
              if (w.tot.bonus > 0) Metric(context.t('Bonus'), inr(w.tot.bonus)),
            Metric(context.t('Total'), inr(w.tot.total), bold: true),
            Metric(context.t('Paid'), inr(w.tot.paid)),
          ],
        ),
        _note(context, context.t('Tap a row to filter by it.')),
        if (cmax > 0) ...[
          _gap(Space.xl),
          _heading(context, context.t('Total by {g}', {'g': g.toLowerCase()}), icon: Icons.bar_chart_rounded),
          HBarList(rows: [for (final x in w.chart) HBarRow(label: x.label, value: x.value, valueText: inr(x.value), color: const Color(0xFF0369A1))], max: cmax),
        ],
      ],
    );
  }
}

// ----------------------------------------------------------------- materials --

class MaterialsView extends StatelessWidget {
  const MaterialsView(this.d, {super.key});
  final MaterialsReport d;

  @override
  Widget build(BuildContext context) {
    final e = d.data;
    final c = context.sp;
    final cubit = context.read<ReportsCubit>();
    final g = materialsGroupLabel(d.group);
    final colors = [c.accent, c.amber, c.doneText, c.moneyOut, c.danger, c.muted];
    return StaggeredColumn(
      spacing: 0,
      children: [
        ReportHeader(title: d.title, period: d.period, filterText: d.filterText),
        _gap(Space.md),
        StatGrid(
          tiles: [
            StatItem(context.t('Total expenses'), e.tot.total, keyName: 'mat-total'),
            StatItem(context.t('Our cost'), e.tot.our, keyName: 'mat-our'),
            StatItem(context.t('Bought on credit'), e.tot.credit),
            StatItem(context.t('To recover (all time)'), e.outTotal, tone: e.outTotal > 0 ? MoneyTone.warn : MoneyTone.normal, keyName: 'mat-recover'),
            StatItem(context.t('Recovered'), e.recovered, tone: MoneyTone.income),
          ],
        ),
        _gap(Space.xl),
        if (e.rows.length > 1 && e.tot.total > 0 && d.group == 'cat') ...[
          DonutChart(
            slices: [for (var i = 0; i < e.rows.length; i++) ChartSlice(e.rows[i].label, e.rows[i].total, colors[i % colors.length])],
            total: e.tot.total,
            semanticLabel: context.t('Expenses by {g}', {'g': g.toLowerCase()}),
          ),
          _gap(Space.lg),
        ],
        _heading(context, g, icon: Icons.category_rounded),
        for (final x in e.rows)
          MetricRow(
            rowKey: ValueKey('mat-row-${x.key}'),
            title: x.label,
            subtitle: context.t('{n} items', {'n': x.count}),
            trailing: Text(inr(x.total), style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
            metrics: [Metric(context.t('Our cost'), inr(x.our)), Metric(context.t('Recover'), inr(x.rec), tone: x.rec > 0 ? MoneyTone.warn : MoneyTone.normal), Metric(context.t('Credit'), inr(x.credit))],
            onTap: () => cubit.drillMaterials(x),
          ),
        MetricRow(
          rowKey: const ValueKey('mat-total-row'),
          emphasize: true,
          title: context.t('Total'),
          subtitle: context.t('{n} items', {'n': e.tot.count}),
          trailing: Text(inr(e.tot.total), style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
          metrics: [Metric(context.t('Our cost'), inr(e.tot.our)), Metric(context.t('Recover'), inr(e.tot.rec)), Metric(context.t('Credit'), inr(e.tot.credit))],
        ),
        _note(context, context.t('Tap a row to filter by it.')),
        if (e.out.isNotEmpty) ...[
          _gap(Space.xl),
          _heading(context, context.t('To recover'), icon: Icons.request_quote_rounded),
          Text(context.t('Outstanding per site, all time (period and category are ignored). Tap to open the site.'), style: Theme.of(context).textTheme.bodySmall),
          _gap(Space.sm),
          for (final x in e.out)
            MetricRow(rowKey: ValueKey('mat-out-${x.site.id}'), title: x.site.name, trailing: Text(inr(x.amt), style: Theme.of(context).textTheme.labelLarge?.copyWith(color: c.amber, fontWeight: FontWeight.w800)), metrics: const [], onTap: () => context.push(Routes.siteDetail(x.site.id))),
        ],
      ],
    );
  }
}

// ----------------------------------------------------------------- suppliers --

class SuppliersView extends StatelessWidget {
  const SuppliersView(this.d, {super.key});
  final SuppliersReport d;

  @override
  Widget build(BuildContext context) {
    final s = d.data;
    final c = context.sp;
    String status(SupplierRow x) => x.still > 0
        ? inr(x.still)
        : x.advance > 0
        ? context.t('Advance {amt}', {'amt': inr(x.advance)})
        : context.t('Settled ✓');
    return StaggeredColumn(
      spacing: 0,
      children: [
        ReportHeader(title: d.title, period: d.period, filterText: ''),
        _gap(Space.md),
        AppButton(key: const ValueKey('pay-a-supplier'), label: context.t('+ Pay a supplier'), icon: Icons.payments_rounded, expand: true, onPressed: () => context.push(Routes.paySupplier())),
        _gap(Space.md),
        StatGrid(
          tiles: [
            StatItem(context.t('Bought on credit'), s.totalCredit, keyName: 'sup-credit'),
            StatItem(context.t('Paid so far'), s.totalPaid, tone: MoneyTone.income, keyName: 'sup-paid'),
            StatItem(context.t('Still to pay'), s.total, tone: s.total > 0 ? MoneyTone.warn : MoneyTone.normal, keyName: 'sup-still'),
            if (s.advance > 0) StatItem(context.t('Advance paid'), s.advance),
          ],
        ),
        _gap(Space.xl),
        _heading(context, context.t('By shop (most owed first)'), icon: Icons.storefront_rounded),
        for (final x in s.all)
          MetricRow(
            rowKey: ValueKey('sup-row-${x.key}'),
            title: x.name,
            trailing: Text(status(x), style: Theme.of(context).textTheme.labelLarge?.copyWith(color: x.still > 0 ? c.amber : c.muted, fontWeight: FontWeight.w800)),
            subtitle: x.credit > 0 || x.paid > 0 ? context.t('Paid {paid} of {credit} bought on credit', {'paid': inr(x.paid), 'credit': inr(x.credit)}) : context.t('Cash purchases only'),
            metrics: const [],
            footer: ProgressBar(fraction: supplierPaidPercent(x) / 100, semanticLabel: context.t('Paid so far')),
            onTap: () => context.push(Routes.supplierDetail(x.name)),
          ),
        _note(context, context.t('Still to pay = bought on credit − paid so far, all time, all sites.')),
        _note(context, context.t('Tap a shop to see its purchases and payments. "Still to pay" is always all time; the period and site filters only change the purchase lists.')),
      ],
    );
  }
}

/// Percent of the credit that is paid (0..100), same rule as the Pay tab.
double supplierPaidPercent(SupplierRow x) => x.credit > 0 ? (x.paid / x.credit * 100).clamp(0, 100).toDouble() : (x.paid > 0 ? 100 : 0);

// --------------------------------------------------------------- profit/loss --

class ProfitLossView extends StatelessWidget {
  const ProfitLossView(this.d, {super.key});
  final ProfitLossReport d;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final max = d.maxBar;
    return StaggeredColumn(
      spacing: 0,
      children: [
        ReportHeader(title: d.title, period: d.period, filterText: d.filterText),
        _gap(Space.md),
        StatGrid(
          tiles: [
            StatItem(context.t('Received'), d.received, tone: MoneyTone.income, keyName: 'pl-received'),
            StatItem(context.t('Labour cost'), d.staff),
            StatItem(context.t('Expenses'), d.exp),
            StatItem(d.profit >= 0 ? context.t('Profit') : context.t('Loss'), d.profit.abs(), tone: d.profit >= 0 ? MoneyTone.income : MoneyTone.danger, keyName: 'pl-profit'),
            StatItem(context.t('To recover'), d.recover, tone: d.recover > 0 ? MoneyTone.warn : MoneyTone.normal),
          ],
        ),
        _gap(Space.xl),
        _heading(context, context.t('All sites – Profit / Loss'), icon: Icons.account_balance_rounded),
        for (final x in d.rows)
          MetricRow(
            rowKey: ValueKey('pl-row-${x.site.id}'),
            title: x.site.name,
            trailing: PlPill(text: plText(x.profit), profit: x.profit >= 0),
            metrics: [
              Metric(context.t('Received'), inr(x.received), tone: MoneyTone.income),
              Metric(context.t('Labour'), inr(x.staff)),
              Metric(context.t('Expenses'), inr(x.exp)),
              Metric(context.t('To recover'), x.pending > 0 ? inr(x.pending) : '–', tone: x.pending > 0 ? MoneyTone.warn : MoneyTone.normal),
            ],
            onTap: () => context.push(Routes.siteReport(x.site.id)),
          ),
        if (d.hasUnassigned)
          MetricRow(
            rowKey: const ValueKey('pl-unassigned'),
            title: context.t('No site'),
            trailing: PlPill(text: plText(-(d.unStaff + d.unExp)), profit: false),
            metrics: [Metric(context.t('Labour'), inr(d.unStaff)), Metric(context.t('Expenses'), inr(d.unExp))],
          ),
        MetricRow(
          rowKey: const ValueKey('pl-total-row'),
          emphasize: true,
          title: context.t('Total'),
          trailing: PlPill(text: plText(d.profit), profit: d.profit >= 0),
          metrics: [
            Metric(context.t('Received'), inr(d.received)),
            Metric(context.t('Labour'), inr(d.staff)),
            Metric(context.t('Expenses'), inr(d.exp)),
            Metric(context.t('To recover'), d.recover > 0 ? inr(d.recover) : '–'),
          ],
        ),
        _note(context, context.t('Cost = labour + recorded expenses.')),
        if (d.rows.isNotEmpty) ...[
          _gap(Space.xl),
          _heading(context, context.t('Received vs Cost (labour + expenses)'), icon: Icons.stacked_bar_chart_rounded),
          for (final x in d.rows)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${x.site.name} · ${plText(x.profit)}', style: tt.titleSmall?.copyWith(color: x.profit >= 0 ? c.ok : c.danger)),
                  HBarList(
                    compact: true,
                    max: max,
                    rows: [
                      HBarRow(label: context.t('Received'), value: x.received, valueText: inr(x.received), color: c.ok),
                      HBarRow(label: context.t('Cost'), value: x.cost, valueText: inr(x.cost), color: c.amber),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

// -------------------------------------------------------------------- weekly --

class WeeklyView extends StatelessWidget {
  const WeeklyView(this.d, {super.key});
  final WeeklyReport d;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReportsCubit>();
    final c = context.sp;
    final oldestFirst = d.weeks.reversed.toList();
    return StaggeredColumn(
      spacing: 0,
      children: [
        ReportHeader(title: d.title, period: d.period, filterText: d.filterText),
        _gap(Space.md),
        BarChart(
          semanticLabel: context.t('Weekly summary'),
          data: [for (final w in oldestFirst) BarDatum(label: shortDate(w.range.from!), value: w.earned, top: w.earned > 0 ? inr(w.earned) : null, highlight: w == d.weeks.first)],
        ),
        _gap(Space.xl),
        for (final w in d.weeks)
          MetricRow(
            rowKey: ValueKey('week-${w.range.from}'),
            title: '${shortDate(w.range.from!)} – ${shortDate(w.range.to!)}',
            trailing: Text(_bal(w.balance), style: Theme.of(context).textTheme.labelLarge?.copyWith(color: MoneyText.colorFor(c, _balTone(w.balance)), fontWeight: FontWeight.w800)),
            metrics: [Metric(context.t('Paid to'), '${w.nPaid}/${w.n}'), Metric(context.t('Earned'), inr(w.earned), bold: true), Metric(context.t('Paid'), inr(w.paid), tone: MoneyTone.income)],
            onTap: () {
              final s = cubit.drillWeek(w);
              context.go(Routes.reportSection(s.slug));
            },
          ),
        _note(context, context.t('Tap a week to see its work and wages. Period filter is ignored here.')),
      ],
    );
  }
}
