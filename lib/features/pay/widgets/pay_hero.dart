import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/animated_count.dart';
import '../../../core/widgets/hero_card.dart';
import '../../../domain/wages.dart';

/// Deep-emerald summary of the To-pay screen. Same palette in light AND dark
/// (always light text, contrast ≥ 4.5): wages to pay | shops to pay, "both
/// together", advances given and done count.
class PayHero extends StatelessWidget {
  const PayHero({super.key, required this.view});
  final ToPayView view;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final people = view.dueList.length;
    final shops = view.supDue.length;
    final onMuted = tt.bodySmall!.copyWith(color: c.onHeroMuted);
    final big = tt.headlineSmall!.copyWith(color: c.onHero, fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()]);
    Widget half({required IconData icon, required String label, required Widget value, required String sub, Key? key}) => Expanded(
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: c.onHeroMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: tt.labelMedium!.copyWith(color: c.onHeroMuted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: value),
          const SizedBox(height: 2),
          Text(sub, style: onMuted, maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
    return HeroCard(
      semanticLabel: context.t('Wages to pay'),
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              half(
                key: const ValueKey('hero-wages'),
                icon: Icons.groups_rounded,
                label: context.t('Wages to pay'),
                value: AnimatedCount(value: view.grand, format: AnimatedCount.money, style: big),
                sub: people == 1 ? context.t('1 person to pay') : context.t('{n} people to pay', {'n': people}),
              ),
              Container(
                width: 1,
                height: 64,
                margin: const EdgeInsets.symmetric(horizontal: Space.md),
                color: c.onHero.withValues(alpha: .22),
              ),
              half(
                key: const ValueKey('hero-shops'),
                icon: Icons.storefront_rounded,
                label: context.t('Shops to pay'),
                value: view.supHidden ? Text('—', style: big) : AnimatedCount(value: view.supTotal, format: AnimatedCount.money, style: big),
                sub: view.supHidden
                    ? context.t('Hidden by staff filter')
                    : shops == 1
                    ? context.t('1 shop to pay')
                    : context.t('{n} shops to pay', {'n': shops}),
              ),
            ],
          ),
          if (view.both != null) ...[
            const SizedBox(height: Space.md),
            Container(
              key: const ValueKey('hero-both'),
              padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 6),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: .22), borderRadius: Radii.rPill),
              child: Text(
                context.t('Both together {amt}', {'amt': inr(view.both!)}),
                style: tt.labelLarge!.copyWith(color: c.onHero),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(
                child: _HeroTile(
                  key: const ValueKey('hero-adv'),
                  label: context.t('Advances given'),
                  value: AnimatedCount(
                    value: view.advTotal,
                    format: AnimatedCount.money,
                    style: tt.titleMedium!.copyWith(color: c.onHero, fontWeight: FontWeight.w800),
                  ),
                  sub: view.advN > 0 ? (view.advN == 1 ? context.t('1 person') : context.t('{n} people', {'n': view.advN})) : null,
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: _HeroTile(
                  key: const ValueKey('hero-done'),
                  label: context.t('Done'),
                  value: AnimatedCount(
                    value: view.nDone,
                    style: tt.titleMedium!.copyWith(color: c.onHero, fontWeight: FontWeight.w800),
                  ),
                  sub: context.t('Nothing left to pay'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroTile extends StatelessWidget {
  const _HeroTile({super.key, required this.label, required this.value, this.sub});
  final String label;
  final Widget value;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm + 2),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: .18), borderRadius: Radii.rMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: tt.labelSmall!.copyWith(color: c.onHeroMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: value),
          if (sub != null)
            Text(
              sub!,
              style: tt.labelSmall!.copyWith(color: c.onHeroMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}
