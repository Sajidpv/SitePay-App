import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format_ui.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../domain/wages.dart';
import '../viewmodel/employee_detail_cubit.dart';
import 'employee_actions.dart';
import 'period_bar.dart';
import 'staff_widgets.dart';

class PaymentsTab extends StatelessWidget {
  const PaymentsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<EmployeeDetailCubit>().state;
    final d = st.data!;
    final f = d.figures;
    final tt = Theme.of(context).textTheme;
    final c = context.sp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PeriodBar(),
        const SizedBox(height: Space.md),
        TileGrid(
          tiles: [
            MetricSpec(context.t('Paid so far'), f.paid, id: 'paid'),
            MetricSpec(d.balanceLabel, f.balance.abs(), tone: f.balance > 0 ? MoneyTone.warn : (f.balance < 0 ? MoneyTone.income : MoneyTone.normal), id: 'balance'),
            MetricSpec(context.t('Wages to pay now'), f.toPay, tone: f.toPay > 0 ? MoneyTone.warn : MoneyTone.normal, full: true, id: 'topay'),
          ],
        ),
        if (!st.periodIsAll)
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: MutedText(context.t('Balance and Wages to pay now are always up to today, not by period.')),
          ),
        BlockTitle(context.t('Payments')),
        if (f.pays.isEmpty)
          EmptyState(icon: Icons.payments_outlined, message: context.t('No payments in this period.'), compact: true)
        else
          for (var i = 0; i < f.pays.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: Stagger(
                index: i,
                child: AppCard(
                  key: ValueKey('pay-${f.pays[i].id}'),
                  padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(context.t('Paid {amt}', {'amt': moneyStr(f.pays[i].amount)}), style: tt.titleMedium)),
                          Text(fmtDate(f.pays[i].createdAt), style: tt.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.t('{from} – {to} · {days}', {'from': fmtDate(f.pays[i].from), 'to': fmtDate(f.pays[i].to), 'days': dayText(f.pays[i].days)}),
                        style: tt.bodySmall,
                      ),
                      if (f.pays[i].carry != 0)
                        Padding(
                          padding: const EdgeInsets.only(top: Space.xs),
                          child: Row(
                            children: [
                              Expanded(
                                child: f.pays[i].due != f.pays[i].total
                                    ? Text(context.t('Due {amt}', {'amt': moneyStr(f.pays[i].due)}), style: tt.bodySmall)
                                    : const SizedBox.shrink(),
                              ),
                              Flexible(
                                child: Text(
                                  f.pays[i].carry > 0
                                      ? context.t('Balance left {amt}', {'amt': moneyStr(f.pays[i].carry)})
                                      : context.t('Extra {amt}', {'amt': moneyStr(-f.pays[i].carry)}),
                                  textAlign: TextAlign.end,
                                  style: tt.labelLarge?.copyWith(color: f.pays[i].carry > 0 ? c.amber : c.text),
                                ),
                              ),
                            ],
                          ),
                        ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AppButton(
                          key: ValueKey('undo-${f.pays[i].id}'),
                          label: context.t('Undo payment'),
                          icon: Icons.undo_rounded,
                          kind: AppButtonKind.ghost,
                          onPressed: () => confirmUndoPayout(context, f.pays[i]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
