import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/js_compat.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/avatar_initial.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/wages.dart';

/// One employee in "To pay" / "Done" (web `PayCard`): who, status badges,
/// the big amount to pay, four figures, Pay / Pay part… / Mark paid and the
/// wages / allowances / OT breakdown.
class EmployeePayCard extends StatelessWidget {
  const EmployeePayCard({super.key, required this.g, required this.paidIn, required this.expanded, required this.onToggle, required this.onPay, required this.onPayPart});
  final PayGroup g;
  final double paidIn;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onPay;
  final VoidCallback onPayPart;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final toPay = g.toPay;
    final due = toPay > 0;
    final badges = <(PillTone, String)>[
      if (g.due <= 0) (PillTone.ok, context.t('Nothing due')) else if (g.bal > 0) (PillTone.warn, context.t('Partly paid')) else (PillTone.warn, context.t('Unpaid')),
      if (g.bal < 0) (PillTone.info, context.t('Advance {amt}', {'amt': inr(-g.bal)})),
      if (!g.emp.active) (PillTone.neutral, context.t('Inactive')),
    ];
    Widget stat(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: tt.labelSmall?.copyWith(color: c.muted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: tt.titleSmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ],
      ),
    );
    return DecoratedBox(
      key: ValueKey('pay-card-${g.emp.id}'),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: Radii.rLg,
        border: Border.all(color: due ? c.amber.withValues(alpha: .45) : (c.isDark ? c.line : Colors.transparent)),
        boxShadow: c.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AvatarInitial(g.emp.name, size: 40),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(g.emp.name, style: tt.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: Space.xs),
                      Wrap(
                        spacing: Space.xs,
                        runSpacing: Space.xs,
                        children: [for (final b in badges) StatusBadge(b.$2, tone: b.$1)],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        due ? context.t('To pay') : context.t('Nothing due'),
                        style: tt.labelSmall?.copyWith(color: c.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          inr(toPay),
                          key: ValueKey('to-pay-${g.emp.id}'),
                          style: tt.titleLarge?.copyWith(color: due ? c.amber : c.muted, fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            Container(
              padding: const EdgeInsets.all(Space.md),
              decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rMd),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      stat(context.t('Days worked'), '${g.recs.length}'),
                      const SizedBox(width: Space.sm),
                      stat(context.t('Earned'), inr(g.total)),
                    ],
                  ),
                  const SizedBox(height: Space.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      stat(context.t('Paid this period'), inr(paidIn)),
                      const SizedBox(width: Space.sm),
                      stat(g.bal < 0 ? context.t('Advance carried') : context.t('Balance carried'), inr(g.bal.abs())),
                    ],
                  ),
                ],
              ),
            ),
            if (due || g.recs.isNotEmpty) ...[
              const SizedBox(height: Space.md),
              if (due)
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: AppButton(label: context.t('Pay {amt}', {'amt': inr(toPay)}), icon: Icons.account_balance_wallet_rounded, expand: true, onPressed: onPay),
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      flex: 2,
                      child: AppButton(label: context.t('Pay part…'), kind: AppButtonKind.secondary, expand: true, onPressed: onPayPart),
                    ),
                  ],
                )
              else
                AppButton(label: context.t('Mark paid'), icon: Icons.check_rounded, kind: AppButtonKind.secondary, expand: true, onPressed: onPay),
            ],
            const SizedBox(height: Space.xs),
            Semantics(
              button: true,
              expanded: expanded,
              label: expanded ? context.t('Hide breakdown') : context.t('Show breakdown'),
              excludeSemantics: true,
              onTap: onToggle,
              child: InkWell(
                key: ValueKey('breakdown-${g.emp.id}'),
                borderRadius: Radii.rMd,
                onTap: onToggle,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: kMinTouch),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(expanded ? context.t('Hide breakdown') : context.t('Show breakdown'), style: tt.labelLarge?.copyWith(color: c.accentInk)),
                      AnimatedRotation(
                        turns: expanded ? .5 : 0,
                        duration: Motion.dur(context, Motion.base),
                        curve: Motion.ease,
                        child: Icon(Icons.expand_more_rounded, color: c.accentInk),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: Motion.dur(context, Motion.base),
              curve: Motion.ease,
              alignment: Alignment.topCenter,
              child: expanded ? _Breakdown(g: g) : const SizedBox(width: double.infinity),
            ),
            if (g.due < 0)
              Padding(
                padding: const EdgeInsets.only(top: Space.sm),
                child: Text(context.t('Advance left after these days: {amt}', {'amt': inr(-g.due)}), style: tt.bodySmall),
              ),
          ],
        ),
      ),
    );
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.g});
  final PayGroup g;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final labels = g.allow.keys.toList();
    final otLabel = g.nAmt == 0
        ? context.t('OT ({h} h)', {'h': jsString(g.otHours)})
        : g.nHrs == 0
        ? context.t('OT (fixed amounts)')
        : context.t('OT ({h} h + {amt} fixed)', {'h': jsString(g.otHours), 'amt': inr(g.otFixed)});
    Widget row(String l, Widget v, {bool total = false}) => Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(l, style: (total ? tt.titleSmall : tt.bodyMedium)?.copyWith(color: total ? c.text : c.muted)),
          ),
          const SizedBox(width: Space.md),
          DefaultTextStyle.merge(
            style: (total ? tt.titleSmall : tt.bodyMedium)!.copyWith(fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()]),
            textAlign: TextAlign.end,
            child: v,
          ),
        ],
      ),
    );
    Widget amt(String s) => Text(s);
    return Padding(
      padding: const EdgeInsets.only(top: Space.xs),
      child: Column(
        children: [
          row(context.t('Days'), amt('${g.recs.length}')),
          row(context.t('Wages'), amt(inr(g.wages))),
          row(
            context.t('Allowances'),
            labels.length <= 1 ? amt(inr(g.allowTotal)) : Column(crossAxisAlignment: CrossAxisAlignment.end, children: [for (final l in labels) Text('$l: ${inr(g.allow[l]!)}')]),
          ),
          row(otLabel, amt(inr(g.ot))),
          row(context.t('Total'), amt(inr(g.total)), total: true),
          if (g.bal != 0) ...[
            row(g.bal > 0 ? context.t('Previous balance owed') : context.t('Previous advance'), amt(g.bal > 0 ? inr(g.bal) : '-${inr(-g.bal)}')),
            row(context.t('Total due'), amt(inr(g.toPay)), total: true),
          ],
        ],
      ),
    );
  }
}
