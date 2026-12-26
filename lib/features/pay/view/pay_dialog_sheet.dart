import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sitepay/core/widgets/toast.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/wages.dart';
import '../viewmodel/pay_dialog_cubit.dart';
import '../viewmodel/payments_bloc.dart';
import '../viewmodel/to_pay_cubit.dart';
import '../widgets/pay_bits.dart';
import '../widgets/synced_field.dart';

/// Opens the amount sheet for a card of the To-pay screen.
Future<bool?> showPayDialog(BuildContext context, PayTarget target) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  useSafeArea: false,
  backgroundColor: Colors.transparent,
  barrierColor: context.sp.scrim,
  builder: (_) => PayDialogSheet(target: target),
);

/// "Mark as paid?" as a bottom sheet (web `PayDialog`).
class PayDialogSheet extends StatelessWidget {
  const PayDialogSheet({super.key, required this.target});
  final PayTarget target;

  @override
  Widget build(BuildContext context) => PayDialogScope(
    target: target,
    onDone: () => Navigator.of(context).pop(true),
    builder: (context) => AppSheet(
      title: context.t('Mark as paid?'),
      actions: payDialogActions(context, onCancel: () => Navigator.of(context).pop(false)),
      child: const PayDialogForm(),
    ),
  );
}

/// Provides the dialog Cubit + the payments Bloc and reacts to the outcome.
class PayDialogScope extends StatelessWidget {
  const PayDialogScope({super.key, required this.target, required this.builder, required this.onDone});
  final PayTarget target;
  final WidgetBuilder builder;

  /// Called after the payment was recorded.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (c) => PayDialogCubit(target, sites: [for (final x in c.read<SitePayRepository>().state.sites) (x.id, x.name)])),
      BlocProvider(create: (c) => PaymentsBloc(c.read<SitePayRepository>())),
    ],
    child: BlocListener<PaymentsBloc, PaymentsState>(
      listenWhen: (a, b) => a.seq != b.seq,
      listener: (context, s) {
        if (s.ok) {
          AppToast.notify(context, context.t('Payment recorded'));
          onDone();
        } else if (s.failed) {
          AppToast.notify(context, context.t(s.error!, s.errorVars), error: true);
        }
      },
      child: Builder(builder: builder),
    ),
  );
}

/// Cancel + "Mark paid" buttons of the sheet bar.
List<Widget> payDialogActions(BuildContext context, {required VoidCallback onCancel}) => [
  AppButton(label: context.t('Cancel'), kind: AppButtonKind.outlined, onPressed: onCancel),
  AppButton(key: const ValueKey('pay-submit'), label: context.t('Mark paid'), onPressed: () => submitPayDialog(context)),
];

/// Validate → confirm → record (web `PayDialog.go`).
Future<void> submitPayDialog(BuildContext context) async {
  final cubit = context.read<PayDialogCubit>();
  final bloc = context.read<PaymentsBloc>();
  final info = cubit.prepare();
  if (info == null) return;
  final s = cubit.state;
  final g = s.g, tg = s.target;
  final c = context.sp;
  final tt = Theme.of(context).textTheme;
  Widget muted(String x) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(x, style: tt.bodySmall?.copyWith(color: c.muted)),
  );
  final ok = await ConfirmDialog.show(
    context,
    title: context.t('Mark as paid?'),
    confirmLabel: context.t('Mark paid'),
    icon: Icons.payments_rounded,
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (info.bonusOnly) ...[
          Text(context.t('Give {name} a bonus of {amt}.', {'name': g.emp.name, 'amt': inr(info.bonus)}), style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
          muted(context.t('It is not deducted from the next pay.')),
          if (g.recs.isNotEmpty) muted(context.t('Only the bonus is paid. Unpaid days stay unpaid.')),
        ] else ...[
          Text(context.t('Pay {name} {amt}.', {'name': g.emp.name, 'amt': inr(info.paid)}), style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
          if (info.bonus > 0) ...[
            muted(context.t('Plus a bonus of {amt}. It is not deducted from the next pay.', {'amt': inr(info.bonus)})),
            muted(context.t('Total to hand over: {amt}', {'amt': inr(info.paid + info.bonus)})),
          ],
          muted(
            info.rest > 0
                ? context.t('{amt} will stay due to {name}.', {'amt': inr(info.rest), 'name': g.emp.name})
                : info.rest < 0
                ? context.t('{amt} extra will be kept as advance and deducted from the next payment.', {'amt': inr(-info.rest)})
                : context.t('This clears everything due.'),
          ),
          if (g.recs.isNotEmpty) muted(context.t('{days} · {from} – {to}', {'days': dayText(g.recs.length), 'from': fmtDate(g.from), 'to': fmtDate(g.to)})),
          muted(context.t('Filters: {note}', {'note': tg.note})),
          if (tg.other > 0) muted(tg.other == 1 ? context.t('1 other unpaid day stays unpaid.') : context.t('{n} other unpaid days stay unpaid.', {'n': tg.other})),
        ],
        muted(context.t('This only records the payment here; it does not transfer money.')),
      ],
    ),
  );
  if (ok) {
    bloc.add(
      WagePayRequested(
        g,
        info.paid,
        siteIds: tg.siteIds,
        note: tg.note,
        bonus: info.bonus,
        bonusNote: s.bonusNote,
        bonusSiteId: s.bonusSiteId.isEmpty ? null : s.bonusSiteId,
      ),
    );
  }
}

/// Figures + amount field (full / partial / extra→advance).
class PayDialogForm extends StatelessWidget {
  const PayDialogForm({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return BlocBuilder<PayDialogCubit, PayDialogState>(
      builder: (context, s) {
        final cubit = context.read<PayDialogCubit>();
        final g = s.g;
        final left = s.left;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(g.emp.name, style: tt.titleMedium),
            const SizedBox(height: Space.xs),
            PayLine(context.t('Wages for the period'), inr(g.total)),
            if (g.bal != 0) PayLine(g.bal > 0 ? context.t('Previous balance owed') : context.t('Previous advance'), g.bal > 0 ? inr(g.bal) : '-${inr(-g.bal)}'),
            PayLine(context.t('Total due'), inr(s.toPay), bold: true),
            if (g.due < 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(context.t('Advance left after these days: {amt}', {'amt': inr(-g.due)}), style: tt.bodySmall),
              ),
            const SizedBox(height: Space.md),
            SyncedField(
              fieldKey: const ValueKey('pay-amount'),
              label: context.t('Amount paying now (₹)'),
              value: s.amount,
              required: !s.bonusOnly,
              money: true,
              autofocus: s.target.partial,
              errorText: s.error == null ? null : context.t(s.error!),
              onChanged: cubit.setAmount,
            ),
            const SizedBox(height: Space.sm),
            Row(
              children: [
                _ModeChip(keyValue: 'chip-full', label: context.t('Full'), on: s.isFull, onTap: cubit.full),
                const SizedBox(width: Space.sm),
                _ModeChip(keyValue: 'chip-partial', label: context.t('Partial'), on: false, onTap: cubit.partial),
              ],
            ),
            if (left != null && !s.bonusOnly)
              Padding(
                padding: const EdgeInsets.only(top: Space.md),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: Text(
                    left > 0
                        ? context.t('Balance {amt} will stay due', {'amt': inr(left)})
                        : left < 0
                        ? context.t('Extra {amt} will be deducted from next pay', {'amt': inr(-left)})
                        : context.t('Fully paid'),
                    key: ValueKey(
                      'left-${left > 0
                          ? 'due'
                          : left < 0
                          ? 'extra'
                          : 'full'}',
                    ),
                    style: tt.titleSmall?.copyWith(color: left > 0 ? c.amber : c.ok),
                  ),
                ),
              ),
            const SizedBox(height: Space.lg),
            SyncedField(
              fieldKey: const ValueKey('pay-bonus'),
              label: context.t('Bonus / extra (₹, optional)'),
              value: s.bonus,
              money: true,
              errorText: s.bonusError == null ? null : context.t(s.bonusError!),
              onChanged: cubit.setBonus,
            ),
            if (s.hasBonus) ...[
              const SizedBox(height: Space.md),
              SyncedField(
                fieldKey: const ValueKey('pay-bonus-note'),
                label: context.t('Bonus note (optional)'),
                value: s.bonusNote,
                maxLength: 200,
                onChanged: cubit.setBonusNote,
              ),
              const SizedBox(height: Space.md),
              AppDropdown<String>(
                key: const ValueKey('pay-bonus-site'),
                label: context.t('Bonus is a cost of'),
                value: s.bonusSiteId,
                items: [('', context.t('General (no site)')), ...s.sites],
                onChanged: (v) => cubit.setBonusSite(v ?? ''),
              ),
              const SizedBox(height: Space.sm),
              Text(context.t('It is not deducted from the next pay.'), style: tt.bodySmall),
              if (s.bonusOnly && g.recs.isNotEmpty) Text(context.t('Only the bonus is paid. Unpaid days stay unpaid.'), style: tt.bodySmall?.copyWith(color: c.amber)),
              if (s.handOver != null)
                Padding(
                  padding: const EdgeInsets.only(top: Space.xs),
                  child: Text(context.t('Total to hand over: {amt}', {'amt': inr(s.handOver!)}), key: const ValueKey('pay-hand-over'), style: tt.titleSmall),
                ),
            ],
            if (g.recs.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Space.sm),
                child: Text(context.t('{days} · {from} – {to}', {'days': dayText(g.recs.length), 'from': fmtDate(g.from), 'to': fmtDate(g.to)}), style: tt.bodySmall),
              ),
          ],
        );
      },
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({required this.keyValue, required this.label, required this.on, required this.onTap});
  final String keyValue;
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Semantics(
      button: true,
      selected: on,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: on ? c.accent : c.card,
        shape: StadiumBorder(side: BorderSide(color: on ? c.accent : c.inputLine)),
        child: InkWell(
          key: ValueKey(keyValue),
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 72),
            padding: const EdgeInsets.symmetric(horizontal: Space.lg),
            alignment: Alignment.center,
            child: Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: on ? c.onAccent : c.text)),
          ),
        ),
      ),
    );
  }
}
