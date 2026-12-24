import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/animated_count.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/avatar_initial.dart';
import '../../../domain/home.dart';
import '../viewmodel/home_cubit.dart';

/// "Today's attendance": present / absent / not marked, wages so far, OT and
/// the avatars of everyone present. Tap → Attendance tab.
class TodayCard extends StatelessWidget {
  const TodayCard({super.key, required this.hasStaff});
  final bool hasStaff;

  @override
  Widget build(BuildContext context) {
    final d = context.select<HomeCubit, TodayData>((c) => c.state.today);
    final today = d.recs.length;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final people = d.people;
    final shown = people.take(6).toList();
    Widget cnt(String label, int n, Color color, IconData icon) => Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: Radii.rPill),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            '$label ',
            style: tt.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
          Text('$n', style: tt.labelLarge?.copyWith(color: color)),
        ],
      ),
    );
    return AppCard(
      onTap: () => context.go(Routes.attendance),
      semanticLabel: '${context.t('Today’s attendance')}: $today / ${d.active}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('Today’s attendance'), style: tt.titleMedium),
                    Text(fmtDate(todayStr(), weekday: true), style: tt.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.muted),
            ],
          ),
          const SizedBox(height: Space.md),
          if (!hasStaff)
            Text(context.t('Add your staff to start marking attendance.'), style: tt.bodyMedium?.copyWith(color: c.muted))
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 5,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '$today', style: tt.displaySmall?.copyWith(fontSize: 38, height: 1)),
                        TextSpan(
                          text: ' / ${d.active} ${context.t('present')}',
                          style: tt.bodyMedium?.copyWith(color: c.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(flex: 3, child: _fig(context, context.t('Wages so far'), d.wages)),
                Expanded(flex: 2, child: _fig(context, context.t('OT'), d.ot)),
              ],
            ),
            if (d.active > 0) ...[
              const SizedBox(height: Space.md),
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  cnt(context.t('Present'), today, c.ok, Icons.check_circle_outline_rounded),
                  cnt(context.t('Absent'), d.absent, c.danger, Icons.cancel_outlined),
                  cnt(context.t('Not marked'), d.unmarked, c.amber, Icons.radio_button_unchecked_rounded),
                ],
              ),
            ],
            const SizedBox(height: Space.md),
            if (people.isNotEmpty)
              Row(
                children: [
                  SizedBox(
                    height: 36,
                    width: 36.0 * (shown.length + (people.length > shown.length ? 1 : 0)) - 10.0 * (shown.length + (people.length > shown.length ? 1 : 0) - 1),
                    child: Stack(
                      children: [
                        for (var i = 0; i < shown.length; i++) Positioned(left: i * 26.0, child: AvatarInitial(shown[i].name)),
                        if (people.length > shown.length)
                          Positioned(
                            left: shown.length * 26.0,
                            child: AvatarInitial('', overflowCount: people.length - shown.length),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(child: Text(context.t('Tap to open attendance'), style: tt.bodySmall)),
                ],
              )
            else
              Text(context.t('Nobody marked yet today. Tap to mark attendance.'), style: tt.bodyMedium?.copyWith(color: c.muted)),
          ],
        ],
      ),
    );
  }

  Widget _fig(BuildContext context, String label, num v) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: tt.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: AnimatedCount(value: v, format: (n) => inr(n), style: tt.titleSmall, duration: const Duration(milliseconds: 600)),
        ),
      ],
    );
  }
}
