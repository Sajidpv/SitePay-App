import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format_ui.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/reports.dart';
import '../viewmodel/employee_detail_cubit.dart';
import 'period_bar.dart';
import 'staff_widgets.dart';

/// `/attendance?date=YYYY-MM-DD` (Attendance feature opens that day).
String attendanceDayUrl(String date) => Uri(path: Routes.attendance, queryParameters: {'date': date}).toString();

/// `₹total · Wage · Food · Vehicle · OT` second line of a day.
String dayBreakdown(EmpDayRow r) => [
  t('Wage {amt}', {'amt': moneyStr(r.a.wage)}),
  for (final x in r.a.allow) '${x.label} ${moneyStr(x.amount)}',
  if (r.a.ot > 0) t('OT {amt}', {'amt': moneyStr(r.a.ot)}),
].join(' · ');

class AttendanceTab extends StatelessWidget {
  const AttendanceTab({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EmployeeDetailCubit>();
    final st = context.watch<EmployeeDetailCubit>().state;
    final d = st.data!;
    final f = d.figures;
    final rows = f.rows;
    final shown = rows.take(st.limit).toList();
    final tt = Theme.of(context).textTheme;
    final c = context.sp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PeriodBar(),
        const SizedBox(height: Space.md),
        TileGrid(
          tiles: [
            MetricSpec(context.t('Days worked'), d.daysWorked, money: false, id: 'days'),
            MetricSpec(context.t('Days absent'), f.leaves.length, money: false, tone: MoneyTone.danger, id: 'absent'),
          ],
        ),
        BlockTitle(context.t('Attendance history')),
        if (rows.isEmpty && f.leaves.isEmpty)
          EmptyState(icon: Icons.event_busy_rounded, message: f.totalAll == 0 ? context.t('No attendance yet.') : context.t('No work recorded in this period.'), compact: true)
        else ...[
          if (rows.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: MutedText(context.t('Showing {n} of {total}', {'n': shown.length, 'total': rows.length})),
            ),
          for (var i = 0; i < shown.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: Stagger(
                index: i,
                child: AppCard(
                  key: ValueKey('day-${shown[i].rec.id}'),
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
                  onTap: () => context.go(attendanceDayUrl(shown[i].rec.date)),
                  semanticLabel: '${fmtDate(shown[i].rec.date)} ${d.siteOf(shown[i].rec)}',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: Text('${fmtDate(shown[i].rec.date)} · ${d.siteOf(shown[i].rec)}', style: tt.titleSmall)),
                          const SizedBox(width: Space.sm),
                          Text(moneyStr(shown[i].a.total), style: tt.titleMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(child: Text(dayBreakdown(shown[i]), style: tt.bodySmall)),
                          if (shown[i].rec.isPaid) ...[const SizedBox(width: Space.sm), StatusBadge(context.t('Paid'), tone: PillTone.ok)],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (rows.length > st.limit) AppButton(label: context.t('Show more'), kind: AppButtonKind.outlined, expand: true, onPressed: cubit.showMore),
          if (f.leaves.isNotEmpty) ...[
            BlockTitle(context.t('Absent days')),
            for (final l in f.leaves.take(st.limit))
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: Opacity(
                  opacity: .85,
                  child: AppCard(
                    key: ValueKey('leave-${l.id}'),
                    outlined: true,
                    tint: c.tile,
                    padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
                    onTap: () => context.go(attendanceDayUrl(l.date)),
                    semanticLabel: '${fmtDate(l.date, weekday: true)} ${context.t('Absent')}',
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(fmtDate(l.date, weekday: true), style: tt.bodyMedium?.copyWith(color: c.muted)),
                          ),
                          StatusBadge(context.t('Absent'), tone: PillTone.danger),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ],
    );
  }
}
