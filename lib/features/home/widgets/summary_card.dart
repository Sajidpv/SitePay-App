import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/animated_count.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/hero_card.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/segmented_pills.dart';
import '../viewmodel/home_cubit.dart';

/// Summary: This month / All time hero (received, spent, profit/loss), the
/// received-vs-spent bars, the "still to receive / collect / wages / owe"
/// lines, site profit counts and "Needs attention".
class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<HomeCubit>().state;
    final cubit = context.read<HomeCubit>();
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final cur = st.summary.cur;
    final all = st.summary.all;
    final profit = cur.profit >= 0;
    final plWord = profit ? context.t('Profit') : context.t('Loss');
    final onHero = c.onHero;

    Widget heroTile(String label, num v) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.md),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .13),
          borderRadius: Radii.rMd,
          border: Border.all(color: Colors.white.withValues(alpha: .18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: tt.bodySmall?.copyWith(color: c.onHeroMuted),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AnimatedCount(
                value: v,
                format: AnimatedCount.money,
                style: tt.titleLarge?.copyWith(color: onHero),
              ),
            ),
          ],
        ),
      ),
    );

    Widget line(String label, double v, {Color? color, VoidCallback? onTap}) => InkWell(
      onTap: onTap,
      borderRadius: Radii.rSm,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(child: Text(label, style: tt.bodyLarge)),
            Text(
              inr(v),
              style: tt.titleSmall?.copyWith(color: color ?? c.text, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            if (onTap != null) Icon(Icons.chevron_right_rounded, color: c.muted),
          ],
        ),
      ),
    );

    VoidCallback? go(bool on, String path) => on ? () => context.go(path) : null;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.xs),
        SegmentedPills<String>(
          expand: true,
          semanticLabel: context.t('Summary'),
          value: st.range,
          options: [('month', context.t('This month')), ('all', context.t('All time'))],
          onChanged: cubit.setRange,
        ),
        const SizedBox(height: Space.md),
        HeroCard(
          semanticLabel: '$plWord ${inr(cur.profit.abs())}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: Radii.rPill),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(profit ? Icons.trending_up_rounded : Icons.trending_down_rounded, size: 16, color: profit ? const Color(0xFF9AF0C6) : const Color(0xFFFFB0BE)),
                        const SizedBox(width: 6),
                        Text(plWord, style: tt.labelMedium?.copyWith(color: onHero)),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(st.month ? context.t('This month') : context.t('All time'), style: tt.bodySmall?.copyWith(color: c.onHeroMuted)),
                ],
              ),
              const SizedBox(height: Space.sm),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: AnimatedCount(
                  value: cur.profit.abs(),
                  format: AnimatedCount.money,
                  style: tt.displaySmall?.copyWith(color: profit ? onHero : const Color(0xFFFFD0D8), fontSize: 36),
                ),
              ),
              const SizedBox(height: Space.md),
              Row(
                children: [
                  heroTile(context.t('Money received'), cur.received),
                  const SizedBox(width: Space.sm),
                  heroTile(context.t('Money spent'), cur.spent),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        HBarList(
          compact: true,
          rows: [
            HBarRow(label: context.t('Received'), value: cur.received, valueText: inr(cur.received), color: c.moneyIn),
            HBarRow(label: context.t('Spent'), value: cur.spent, valueText: inr(cur.spent), color: c.moneyOut),
          ],
          max: cur.received > cur.spent ? cur.received : cur.spent,
        ),
        Divider(color: c.line),
        line(context.t('Still to receive'), all.stillRecv),
        line(context.t('To collect from client'), all.collect, color: all.collect > 0 ? c.amber : null, onTap: go(all.collect > 0, Routes.reportSection('expenses'))),
        line(context.t('Wages to pay'), all.wages, color: all.wages > 0 ? c.amber : null, onTap: go(all.wages > 0, Routes.pay)),
        line(context.t('Owe to shops'), all.owe, color: all.owe > 0 ? c.amber : null, onTap: go(all.owe > 0, Routes.reportSection('suppliers'))),
        if (st.summary.nSites > 0)
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: Text(
              context.t(st.summary.nSites == 1 ? '{n} site: {p} in profit, {l} in loss' : '{n} sites: {p} in profit, {l} in loss', {
                'n': st.summary.nSites,
                'p': st.summary.nProfit,
                'l': st.summary.nLoss,
              }),
              style: tt.bodySmall,
            ),
          ),
        if (st.summary.attention.isNotEmpty) ...[
          const SizedBox(height: Space.md),
          Semantics(
            header: true,
            child: Text(context.t('Needs attention'), style: tt.labelMedium?.copyWith(color: c.muted)),
          ),
          const SizedBox(height: Space.xs),
          for (final a in st.summary.attention)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.xs),
              child: Material(
                color: a.kind == 'loss' ? c.badBg : c.warnBg,
                borderRadius: Radii.rMd,
                child: InkWell(
                  borderRadius: Radii.rMd,
                  onTap: () => context.go(switch (a.kind) {
                    'loss' => a.siteId != null ? Routes.siteReport(a.siteId!) : Routes.sites,
                    'wages' => Routes.pay,
                    'owe' => Routes.reportSection('suppliers'),
                    _ => Routes.reportSection('expenses'),
                  }),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
                      child: Row(
                        children: [
                          Icon(a.kind == 'loss' ? Icons.trending_down_rounded : Icons.schedule_rounded, size: 20, color: a.kind == 'loss' ? c.cancelText : c.warnText),
                          const SizedBox(width: Space.sm),
                          Expanded(
                            child: Text(
                              a.text,
                              style: tt.bodyMedium?.copyWith(color: a.kind == 'loss' ? c.cancelText : c.warnText, fontWeight: FontWeight.w700),
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: a.kind == 'loss' ? c.cancelText : c.warnText),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: cubit.toggleCollapsed,
                  borderRadius: Radii.rSm,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Semantics(
                      button: true,
                      expanded: !st.collapsed,
                      child: Row(
                        children: [
                          AnimatedRotation(
                            turns: st.collapsed ? -.25 : 0,
                            duration: Motion.dur(context),
                            curve: Motion.ease,
                            child: Icon(Icons.expand_more_rounded, color: c.accent),
                          ),
                          const SizedBox(width: Space.xs),
                          Text(context.t('Summary'), style: tt.titleMedium),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (st.collapsed) MoneyText(cur.profit.abs(), tone: profit ? MoneyTone.income : MoneyTone.danger, style: tt.labelLarge),
            ],
          ),
          AnimatedSize(
            duration: Motion.dur(context),
            curve: Motion.ease,
            alignment: Alignment.topCenter,
            child: st.collapsed ? const SizedBox(width: double.infinity) : body,
          ),
        ],
      ),
    );
  }
}
