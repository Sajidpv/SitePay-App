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
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/money_text.dart';
import '../../../domain/calc.dart';
import '../../../domain/wages.dart';
import '../viewmodel/employee_detail_cubit.dart';
import 'employee_actions.dart';
import 'employee_form_sheet.dart';
import 'period_bar.dart';
import 'report_share.dart';
import 'staff_widgets.dart';

/// Overview: rates, actions (Edit / Make inactive-active / Delete), period
/// numbers, per-site breakdown, share row.
class OverviewTab extends StatelessWidget {
  const OverviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<EmployeeDetailCubit>().state;
    final d = st.data!;
    final e = d.employee;
    final f = d.figures;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KeyValueRow(context.t('Daily wage'), moneyStr(e.dailyWage)),
              KeyValueRow(context.t('OT rate per hour'), moneyStr(e.effOt)),
              KeyValueRow(
                context.t('Allowances'),
                e.allowances.isEmpty ? context.t('No allowances') : e.allowances.map((a) => '${alLabel(a.label)} ${moneyStr(a.amount)}').join(', '),
                valueStyle: tt.bodyMedium,
              ),
              if (!e.active && (e.leftOn.isNotEmpty || e.leftNote.isNotEmpty))
                Padding(
                  padding: const EdgeInsets.only(top: Space.xs),
                  child: MutedText(
                    [
                      if (e.leftOn.isNotEmpty) context.t('Left {date}', {'date': fmtDate(e.leftOn)}),
                      if (e.leftNote.isNotEmpty) e.leftNote,
                    ].join(' · '),
                  ),
                ),
              const SizedBox(height: Space.md),
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  AppButton(
                    label: context.t('Edit'),
                    icon: Icons.edit_rounded,
                    kind: AppButtonKind.secondary,
                    onPressed: () => showEmployeeForm(context, employeeId: e.id),
                  ),
                  if (e.active)
                    AppButton(
                      label: context.t('Make inactive'),
                      icon: Icons.pause_circle_outline_rounded,
                      kind: AppButtonKind.outlined,
                      onPressed: () => confirmMakeInactive(context),
                    )
                  else
                    AppButton(label: context.t('Make active'), icon: Icons.play_circle_outline_rounded, kind: AppButtonKind.outlined, onPressed: () => confirmReactivate(context)),
                  AppButton(label: context.t('Delete'), icon: Icons.delete_outline_rounded, kind: AppButtonKind.dangerSoft, onPressed: () => confirmDelete(context)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.lg),
        const PeriodBar(),
        const SizedBox(height: Space.md),
        TileGrid(
          tiles: [
            MetricSpec(context.t('Days worked'), d.daysWorked, money: false, id: 'days'),
            MetricSpec(context.t('Total earned'), f.earned, id: 'earned'),
            if (f.bonus > 0) MetricSpec(context.t('Bonus'), f.bonus, id: 'bonus'),
            MetricSpec(context.t('Paid so far'), f.paid, id: 'paid'),
            MetricSpec(d.balanceLabel, f.balance.abs(), tone: f.balance > 0 ? MoneyTone.warn : MoneyTone.normal, id: 'balance'),
            MetricSpec(context.t('Wages to pay now'), f.toPay, tone: f.toPay > 0 ? MoneyTone.warn : MoneyTone.normal, full: true, id: 'topay'),
          ],
        ),
        if (!st.periodIsAll)
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: MutedText(context.t('Balance and Wages to pay now are always up to today, not by period.')),
          ),
        BlockTitle(context.t('By site')),
        if (f.bySite.isEmpty)
          EmptyState(icon: Icons.apartment_rounded, message: context.t('No work recorded in this period.'), compact: true)
        else
          AppCard(
            child: HBarList(
              rows: [for (final x in f.bySite) HBarRow(label: x.label, value: x.total, valueText: '${dayText(x.days)} · ${moneyStr(x.total)}', color: c.moneyOut)],
            ),
          ),
        const SizedBox(height: Space.lg),
        AppButton(
          label: context.t('Open full report'),
          icon: Icons.assignment_rounded,
          kind: AppButtonKind.secondary,
          expand: true,
          onPressed: () => context.go(Routes.staffDetail(e.id, tab: 'report')),
        ),
        const SizedBox(height: Space.md),
        const EmployeeShareBar(),
      ],
    );
  }
}
