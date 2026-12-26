import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sitepay/core/routing/routes.dart';
import 'package:sitepay/core/routing/sheet_page.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/wages.dart';
import '../viewmodel/pay_employee_cubit.dart';
import '../widgets/pay_bits.dart';
import 'pay_dialog_sheet.dart';

/// `/add/pay-employee[?employeeId=]`: choose any employee (active or not), see
/// what is due, then pay with the same rules as the Pay tab.
class PayEmployeeSheet extends StatelessWidget {
  const PayEmployeeSheet({super.key, this.employeeId});
  final String? employeeId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => PayEmployeeCubit(c.read<SitePayRepository>(), initialId: employeeId),
    child: BlocBuilder<PayEmployeeCubit, PayEmployeeState>(
      builder: (context, s) {
        final cubit = context.read<PayEmployeeCubit>();
        if (s.step == PayEmployeeStep.pay && cubit.target != null) {
          return PayDialogScope(
            key: ValueKey('pay-${s.selectedId}'),
            target: cubit.target!,
            onDone: () => closeRoute(context, fallback: Routes.pay),
            builder: (context) => AppSheet(
              title: context.t('Mark as paid?'),
              actions: payDialogActions(context, onCancel: cubit.back),
              child: const PayDialogForm(),
            ),
          );
        }
        return AppSheet(
          title: context.t('Pay employee'),
          actions: [
            AppButton(label: context.t('Cancel'), kind: AppButtonKind.outlined, onPressed: () => closeRoute(context, fallback: Routes.pay)),
            AppButton(key: const ValueKey('pay-next'), label: context.t('Next'), onPressed: s.selected ? cubit.next : null),
          ],
          child: _PickStep(state: s),
        );
      },
    ),
  );
}

class _PickStep extends StatelessWidget {
  const _PickStep({required this.state});
  final PayEmployeeState state;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final cubit = context.read<PayEmployeeCubit>();
    final s = state;
    if (!s.hasEmployees) {
      return Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Text(context.t('No employees yet.'), textAlign: TextAlign.center, style: tt.bodyMedium),
      );
    }
    final g = s.group;
    final emp = g?.emp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppDropdown<String>(
          label: context.t('Employee'),
          required: true,
          hint: context.t('Select employee'),
          value: s.selectedId.isEmpty ? null : s.selectedId,
          items: [for (final e in s.employees) (e.id, e.active ? e.name : '${e.name} (${context.t('Inactive')})')],
          onChanged: (v) => cubit.select(v ?? ''),
        ),
        if (g != null && emp != null) ...[
          const SizedBox(height: Space.md),
          Container(
            key: const ValueKey('pay-emp-summary'),
            padding: const EdgeInsets.all(Space.md + 2),
            decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (s.owed > 0) ...[
                  PayLine(context.t('Still to pay'), inr(s.owed), bold: true, color: c.amber),
                  Text(
                    [
                      if (g.recs.isNotEmpty) '${dayText(g.recs.length)} · ${inr(g.total)}',
                      if (g.bal > 0) context.t('Balance owed {amt}', {'amt': inr(g.bal)}),
                    ].join(' · '),
                    style: tt.bodySmall,
                  ),
                ] else
                  Text(context.t('Nothing due to {name}', {'name': emp.name}), style: tt.bodyMedium?.copyWith(color: c.muted)),
                if (s.advance > 0) PayLine(context.t('Advance already given'), inr(s.advance)),
                if (s.owed == 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(context.t('Anything you pay now will be kept as advance.'), style: tt.bodySmall),
                  ),
                if (s.owed == 0) Text(context.t('To give a bonus instead, use the Bonus field on the next step.'), style: tt.bodySmall),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
