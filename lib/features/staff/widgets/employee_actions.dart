import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/utils/number_format_ui.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../data/models/payout.dart';
import '../../../domain/wages.dart';
import '../viewmodel/employee_detail_cubit.dart';
import 'staff_widgets.dart';

Widget _paras(List<String> lines) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [for (final l in lines) Padding(padding: const EdgeInsets.only(bottom: 6), child: MutedText(l))],
);

/// "Make {name} inactive?" – then makes the employee inactive.
Future<void> confirmMakeInactive(BuildContext context) async {
  final cubit = context.read<EmployeeDetailCubit>();
  final d = cubit.state.data;
  if (d == null) return;
  final name = d.employee.name;
  final ok = await ConfirmDialog.show(
    context,
    title: t('Make {name} inactive?', {'name': name}),
    confirmLabel: t('Make inactive'),
    danger: true,
    body: t('{name} will no longer appear in the Attendance list or the daily popup, and cannot be ticked present on new days.', {'name': name}),
    content: _paras([
      d.figures.unpaidAmt > 0
          ? t(
              'Past attendance, payments and reports are kept. They stay in the Staff list and in Pay, where {amt} unpaid is still visible and payable. You can reactivate them any time.',
              {'amt': moneyStr(d.figures.unpaidAmt)},
            )
          : t('Past attendance, payments and reports are kept. They stay in the Staff list. You can reactivate them any time.'),
    ]),
  );
  if (ok) cubit.makeInactive();
}

/// "Reactivate {name}?"
Future<void> confirmReactivate(BuildContext context) async {
  final cubit = context.read<EmployeeDetailCubit>();
  final name = cubit.state.employee?.name;
  if (name == null) return;
  final ok = await ConfirmDialog.show(
    context,
    title: t('Reactivate {name}?', {'name': name}),
    confirmLabel: t('Reactivate'),
    icon: Icons.person_add_alt_1_rounded,
    body: t('{name} will appear again in the Attendance list and the daily popup.', {'name': name}),
  );
  if (ok) cubit.makeActive();
}

/// "Delete {name}?" – deletes the employee with all attendance / absences /
/// payments, then returns to the Staff list.
Future<void> confirmDelete(BuildContext context) async {
  final cubit = context.read<EmployeeDetailCubit>();
  final st = cubit.state;
  final d = st.data;
  if (d == null) return;
  final name = d.employee.name;
  final ok = await ConfirmDialog.show(
    context,
    title: t('Delete {name}?', {'name': name}),
    confirmLabel: t('Delete employee'),
    danger: true,
    body: t('"{name}" will be deleted together with {a} attendance records and {b} payments.', {'name': name, 'a': st.nAtt, 'b': st.nPay}),
    content: _paras([
      if (d.figures.toPay > 0) t('{amt} wages still to pay to {name} will no longer be tracked.', {'amt': moneyStr(d.figures.toPay), 'name': name}),
      t('Site costs, reports and totals change because this work is removed. This cannot be undone. Consider making the employee inactive instead.'),
    ]),
  );
  if (!ok || !context.mounted) return;
  final router = GoRouter.of(context);
  cubit.delete();
  router.go(Routes.staff);
}

/// "Undo payment?" – the days become unpaid again.
Future<void> confirmUndoPayout(BuildContext context, Payout p) async {
  final cubit = context.read<EmployeeDetailCubit>();
  final name = cubit.state.employee?.name ?? t('this employee');
  final ok = await ConfirmDialog.show(
    context,
    title: t('Undo payment?'),
    confirmLabel: t('Undo payment'),
    danger: true,
    body: p.isBonusOnly ? t('The bonus of {amt} to {name} will be removed from history.', {'amt': moneyStr(p.bonus), 'name': name}) : t('The payment of {amt} to {name} ({from} – {to}, {days}) will be removed from history.', {
      'amt': moneyStr(p.paidOut),
      'name': name,
      'from': fmtDate(p.from),
      'to': fmtDate(p.to),
      'days': dayText(p.days),
    }),
    content: _paras([
      if (p.bonus > 0 && !p.isBonusOnly) t('This includes the bonus of {amt}.', {'amt': moneyStr(p.bonus)}),
      if (!p.isBonusOnly) t("Those days become unpaid again and show in Pay. Wages are recalculated from the employee's current rates. If you really paid cash, it is not returned by this app."),
      if (p.carry != 0) t('The balance of {name} goes back to what it was before this payment.', {'name': name}),
    ]),
  );
  if (ok) cubit.undoPayout(p.id);
}
