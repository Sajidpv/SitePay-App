import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/figures.dart';
import '../viewmodel/sites_cubit.dart';
import 'badges.dart';
import 'progress_bar.dart';

/// A site on the Sites tab: name, status + type badges, key figures, client.
/// The ⋯ button (44 px) opens the site menu and never triggers the card tap.
class SiteCard extends StatelessWidget {
  const SiteCard({super.key, required this.data, required this.onOpen, required this.onMore});
  final SiteCardData data;
  final VoidCallback onOpen;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final s = data.site;
    final m = data.money;
    final profit = m.profit;
    return AppCard(
      onTap: onOpen,
      semanticLabel: s.name,
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.sm, Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: Space.sm, right: Space.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name, style: tt.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: Space.sm),
                      Wrap(
                        spacing: Space.sm,
                        runSpacing: Space.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SiteStatusPill(status: data.status),
                          SiteTypeBadge(isContract: s.isContract),
                          if (m.hasActivity) PlPill(text: plText(profit), profit: profit >= 0),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: context.t('More options for {name}', {'name': s.name}),
                excludeSemantics: true,
                onTap: onMore,
                child: IconButton(
                  key: Key('more-${s.id}'),
                  onPressed: onMore,
                  tooltip: context.t('More options for {name}', {'name': s.name}),
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(Icons.more_horiz_rounded, color: c.muted),
                ),
              ),
            ],
          ),
          if (s.clientName.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            Row(
              children: [
                Icon(Icons.person_outline_rounded, size: 16, color: c.muted),
                const SizedBox(width: Space.xs),
                Expanded(
                  child: Text(
                    s.clientName,
                    style: tt.bodyMedium?.copyWith(color: c.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          if (s.isContract && (s.contractAmount ?? 0) > 0) ...[
            const SizedBox(height: Space.md),
            Text(
              context.t('{p}% of contract received · {recv} of {total}', {'p': m.contractPct, 'recv': inr(m.contractReceived), 'total': inr(s.contractAmount!)}),
              style: tt.bodySmall,
            ),
            const SizedBox(height: Space.xs + 2),
            ProgressBar(fraction: m.contractPct / 100, semanticLabel: context.t('{p}% of contract received', {'p': m.contractPct})),
          ],
          const SizedBox(height: Space.md),
          Padding(
            padding: const EdgeInsets.only(right: Space.md),
            child: Column(
              children: [
                if (s.isContract) KeyValueRow(label: context.t('Contract amount'), value: inr(s.contractAmount ?? 0)),
                KeyValueRow(label: context.t('Received'), value: inr(m.received), valueColor: c.ok),
                if (m.extraReceived > 0)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.t('· Contract {c} · Extra {e}', {'c': inr(m.contractReceived), 'e': inr(m.extraReceived)}),
                      style: tt.bodySmall?.copyWith(color: c.muted),
                    ),
                  ),
                if (s.isContract) KeyValueRow(label: context.t('Balance'), value: inr(m.balance ?? 0), valueColor: (m.balance ?? 0) < 0 ? c.danger : null),
                KeyValueRow(label: context.t('Labour cost booked'), value: inr(m.labour)),
                KeyValueRow(label: context.t('Expenses'), value: inr(m.expenses)),
                if (m.recover > 0) KeyValueRow(label: context.t('To recover'), value: inr(m.recover), valueColor: c.amber),
                if (m.over > 0) KeyValueRow(label: context.t('Extra received'), value: inr(m.over), valueColor: c.ok),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
