import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format_ui.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/avatar_initial.dart';
import '../../../core/widgets/status_badge.dart';
import '../viewmodel/staff_list_cubit.dart';

/// One employee of the Staff list: avatar, name, wage per day, Active/Inactive
/// badge, amount to pay or advance, chevron.
class StaffRowCard extends StatelessWidget {
  const StaffRowCard({super.key, required this.row, required this.onTap});
  final StaffRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final owed = row.unpaid > 0;
    final adv = !owed && row.advance > 0;
    return AppCard(
      onTap: onTap,
      semanticLabel: row.name,
      padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
      child: Row(
        children: [
          AvatarInitial(row.name, size: 44),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.name, style: tt.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(context.t('{amt} / day', {'amt': moneyStr(row.dailyWage)}), style: tt.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (row.subtitle.isNotEmpty)
                  Text(
                    row.subtitle,
                    style: tt.bodySmall?.copyWith(color: c.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: Space.xs),
                StatusBadge(row.active ? context.t('Active') : context.t('Inactive'), tone: row.active ? PillTone.ok : PillTone.neutral, dot: true),
              ],
            ),
          ),
          const SizedBox(width: Space.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 112),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(adv ? context.t('Advance') : context.t('Unpaid'), style: tt.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(
                  moneyStr(owed ? row.unpaid : row.advance),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleMedium?.copyWith(color: owed ? c.amber : (adv ? c.ok : c.text), fontFeatures: const [FontFeature.tabularFigures()]),
                ),
                if (owed && row.balance != 0)
                  Text(
                    row.balance > 0 ? context.t('Balance owed {amt}', {'amt': moneyStr(row.balance)}) : context.t('Advance {amt}', {'amt': moneyStr(row.advance)}),
                    style: tt.bodySmall,
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: c.muted),
        ],
      ),
    );
  }
}
