import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/js_compat.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/segmented_pills.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/home.dart';
import '../viewmodel/home_cubit.dart';

/// First-run card when there is no site and no employee yet.
class WelcomeCard extends StatelessWidget {
  const WelcomeCard({super.key});
  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        EmptyState(
          compact: true,
          icon: Icons.insights_rounded,
          title: context.t('Your overview will appear here'),
          message: context.t('Add a site and your staff, then mark attendance. Charts and tips will show up here.'),
        ),
        Row(
          children: [
            Expanded(
              child: AppButton(label: context.t('Go to Sites'), onPressed: () => context.go(Routes.sites)),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: AppButton(label: context.t('Go to Staff'), kind: AppButtonKind.outlined, onPressed: () => context.go(Routes.staff)),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Up to five tappable one-line facts.
class InsightsCard extends StatelessWidget {
  const InsightsCard({super.key});
  @override
  Widget build(BuildContext context) {
    final list = context.select<HomeCubit, List<HomeInsight>>((c) => c.state.data.insights);
    if (list.isEmpty) return const SizedBox.shrink();
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    Color dot(String k) => switch (k) {
      'site' => c.accentStrong,
      'today' => c.moneyIn,
      'wages' => c.amber,
      'sup' => c.amber,
      _ => c.accentStrong,
    };
    String? path(HomeInsight i) => switch (i.kind) {
      'site' => i.siteId != null ? Routes.siteReport(i.siteId!) : Routes.sites,
      'today' => Routes.attendance,
      'wages' => Routes.pay,
      'sup' => Routes.reportSection('suppliers'),
      _ => null,
    };
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: context.t('Insights'), icon: Icons.lightbulb_outline_rounded),
          const SizedBox(height: Space.xs),
          for (final i in list)
            InkWell(
              borderRadius: Radii.rSm,
              onTap: path(i) == null ? null : () => context.go(path(i)!),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.sm),
                  child: Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(color: dot(i.kind), shape: BoxShape.circle),
                      ),
                      const SizedBox(width: Space.md),
                      Expanded(child: Text(i.text, style: tt.bodyMedium)),
                      if (path(i) != null) Icon(Icons.chevron_right_rounded, color: c.muted),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Spend split donut.
class SpendCard extends StatelessWidget {
  const SpendCard({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<HomeCubit>().state;
    final cur = st.data.cur;
    final tt = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: context.t('Where the money went'),
            icon: Icons.donut_large_rounded,
            trailing: Text(st.month ? context.t('This month') : context.t('All time'), style: tt.bodySmall),
          ),
          const SizedBox(height: Space.md),
          if (cur.spent > 0)
            DonutChart(
              key: ValueKey('donut-${st.range}'),
              semanticLabel: context.t('Chart of where the money went'),
              total: cur.spent,
              slices: [for (final s in st.data.slices) ChartSlice(s.label, s.value, Color(s.color))],
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.md),
              child: Text(context.t('No spending yet in this period.'), style: tt.bodyMedium?.copyWith(color: context.sp.muted)),
            ),
        ],
      ),
    );
  }
}

/// Labour cost per day, 7 / 30 days.
class LabourCard extends StatelessWidget {
  const LabourCard({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<HomeCubit>().state;
    final cubit = context.read<HomeCubit>();
    final tt = Theme.of(context).textTheme;
    final days = st.days;
    final n = st.span;
    final total = r2(days.fold<double>(0, (s, x) => s + x.cost));
    String lab(int i) => n <= 7 ? '${parseDay(days[i].date)}' : (i % 5 == 4 || i == n - 1 ? '${parseDay(days[i].date)}' : '');
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: context.t('Labour cost per day'), icon: Icons.bar_chart_rounded),
          const SizedBox(height: Space.md),
          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedPills<int>(value: n, options: [(7, context.t('7 days')), (30, context.t('30 days'))], onChanged: cubit.setSpan),
          ),
          const SizedBox(height: Space.lg),
          if (days.any((x) => x.cost > 0)) ...[
            BarChart(
              key: ValueKey('bars-$n'),
              semanticLabel: context.t('Labour cost per day: {amt} in total', {'amt': inr(total)}),
              data: [
                for (var i = 0; i < days.length; i++)
                  BarDatum(
                    label: lab(i),
                    value: days[i].cost,
                    top: n <= 7 && days[i].cost > 0 ? inr(days[i].cost).replaceFirst('₹', '') : null,
                    bottom: n <= 7 ? '${days[i].count}' : null,
                    highlight: i == days.length - 1,
                  ),
              ],
            ),
            const SizedBox(height: Space.sm),
            Text(n <= 7 ? context.t('Number under each day = people present.') : context.t('Day of the month shown under the bars.'), style: tt.bodySmall),
          ] else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.md),
              child: Text(context.t('No attendance in these days yet.'), style: tt.bodyMedium?.copyWith(color: context.sp.muted)),
            ),
        ],
      ),
    );
  }

  static int parseDay(String ds) => int.parse(ds.substring(8, 10));
}

/// Top sites by spending with profit / loss pills.
class SitesSpendCard extends StatelessWidget {
  const SitesSpendCard({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<HomeCubit>().state;
    final tt = Theme.of(context).textTheme;
    final rows = st.data.sitesBy;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: context.t('Sites by spending'),
            icon: Icons.apartment_rounded,
            trailing: Text(st.month ? context.t('This month') : context.t('All time'), style: tt.bodySmall),
          ),
          const SizedBox(height: Space.sm),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.md),
              child: Text(context.t('No site spending yet in this period.'), style: tt.bodyMedium?.copyWith(color: context.sp.muted)),
            )
          else
            HBarList(
              rows: [
                for (final x in rows)
                  HBarRow(
                    label: x.site.name,
                    value: x.cost,
                    valueText: inr(x.cost),
                    onTap: () => context.go(Routes.siteReport(x.site.id)),
                    trailing: PlPill(profit: x.profit >= 0, text: '${x.profit >= 0 ? context.t('Profit') : context.t('Loss')} ${inr(x.profit.abs())}'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Wages paid in the period vs still to pay.
class WagesCard extends StatelessWidget {
  const WagesCard({super.key});
  @override
  Widget build(BuildContext context) {
    final st = context.watch<HomeCubit>().state;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final d = st.data;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: context.t('Wages: paid and to pay'),
            icon: Icons.account_balance_wallet_outlined,
            trailing: Text('${context.t('Paid')}: ${st.month ? context.t('This month') : context.t('All time')}', style: tt.bodySmall),
          ),
          const SizedBox(height: Space.sm),
          if (d.paid > 0 || d.dueTotal > 0)
            HBarList(
              compact: true,
              rows: [
                HBarRow(label: context.t('Wages paid'), value: d.paid, valueText: inr(d.paid), color: c.moneyIn),
                HBarRow(
                  label: context.t('Wages to pay'),
                  value: d.dueTotal,
                  valueText: inr(d.dueTotal),
                  color: c.moneyOut,
                  onTap: d.dueTotal > 0 ? () => context.go(Routes.pay) : null,
                ),
              ],
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.md),
              child: Text(context.t('No wages paid or due yet.'), style: tt.bodyMedium?.copyWith(color: c.muted)),
            ),
        ],
      ),
    );
  }
}
