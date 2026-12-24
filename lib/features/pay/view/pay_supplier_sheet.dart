import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sitepay/core/routing/routes.dart';
import 'package:sitepay/core/routing/sheet_page.dart';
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
import '../viewmodel/payments_bloc.dart';
import '../viewmodel/supplier_pay_cubit.dart';
import '../widgets/filter_sheets.dart';
import '../widgets/pay_bits.dart';
import '../widgets/synced_field.dart';

/// `/add/pay-supplier[?supplier=][&payment=]` (web `SupPayForm`): pick or name
/// a shop, amount (extra = advance), date, note. With `payment=` it edits (and
/// can delete) one recorded payment.
class PaySupplierSheet extends StatelessWidget {
  const PaySupplierSheet({super.key, this.supplier, this.paymentId});
  final String? supplier;
  final String? paymentId;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (c) => SupplierPayCubit(c.read<SitePayRepository>(), supplier: supplier, paymentId: paymentId),
      ),
      BlocProvider(create: (c) => PaymentsBloc(c.read<SitePayRepository>())),
    ],
    child: BlocListener<PaymentsBloc, PaymentsState>(
      listenWhen: (a, b) => a.seq != b.seq,
      listener: (context, s) {
        if (s.ok) {
          AppToast.notify(
            context,
            context.t(
              s.kind == PaymentsKind.supplierDeleted
                  ? 'Payment deleted'
                  : s.kind == PaymentsKind.supplierEdited
                  ? 'Changes saved'
                  : 'Payment recorded',
            ),
          );
          closeRoute(context, fallback: Routes.pay);
        } else if (s.failed) {
          context.read<SupplierPayCubit>().showError(s.error!);
        }
      },
      child: const _SupplierForm(),
    ),
  );
}

class _SupplierForm extends StatelessWidget {
  const _SupplierForm();

  Future<void> _save(BuildContext context) async {
    final cubit = context.read<SupplierPayCubit>();
    final bloc = context.read<PaymentsBloc>();
    final info = cubit.prepare();
    if (info == null) return;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    Widget muted(String x) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(x, style: tt.bodySmall?.copyWith(color: c.muted)),
    );
    final date = cubit.state.date;
    final ok = await ConfirmDialog.show(
      context,
      title: info.editing ? context.t('Save changes to this payment?') : context.t('Record {amt} paid to {name}?', {'amt': inr(info.amount), 'name': info.shown}),
      confirmLabel: info.editing ? context.t('Save changes') : context.t('Record payment'),
      icon: Icons.payments_rounded,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t('{amt} paid to {name} on {date}.', {'amt': inr(info.amount), 'name': info.shown, 'date': fmtDate(date)}),
            style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          muted(
            info.over > 0
                ? context.t('This is {over} more than you owe {name}. The extra {over} will show as Advance paid.', {'over': inr(info.over), 'name': info.shown})
                : context.t('Still to pay {name} after this: {amt}.', {'name': info.shown, 'amt': inr(info.stillAfter)}),
          ),
          muted(context.t('This only records the payment here; it does not transfer money.')),
        ],
      ),
    );
    if (ok) bloc.add(SupplierPayRequested(info.input, editId: cubit.state.editing?.id));
  }

  Future<void> _delete(BuildContext context) async {
    final pay = context.read<SupplierPayCubit>().state.editing;
    if (pay == null) return;
    final bloc = context.read<PaymentsBloc>();
    final c = context.sp;
    final ok = await ConfirmDialog.show(
      context,
      title: context.t('Delete this payment?'),
      confirmLabel: context.t('Delete payment'),
      danger: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t('{amt} paid to {name} on {date} will be deleted.', {'amt': inr(pay.amount), 'name': pay.supplier, 'date': fmtDate(pay.date)}),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              context.t('What you still owe {name} goes up by {amt}. This cannot be undone.', {'name': pay.supplier, 'amt': inr(pay.amount)}),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.muted),
            ),
          ),
        ],
      ),
    );
    if (ok) bloc.add(SupplierPaymentDeleteRequested(pay.id));
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<SupplierPayCubit, SupplierPayState>(
    builder: (context, s) {
      final cubit = context.read<SupplierPayCubit>();
      final c = context.sp;
      final tt = Theme.of(context).textTheme;
      final cur = s.cur;
      final err = s.error == null ? null : context.t(s.error!);
      return AppSheet(
        title: s.editing != null ? context.t('Edit payment to supplier') : context.t('Pay supplier'),
        actions: [
          AppButton(label: context.t('Cancel'), kind: AppButtonKind.outlined, onPressed: () => closeRoute(context, fallback: Routes.pay)),
          if (s.editing != null) AppButton(key: const ValueKey('sup-delete'), label: context.t('Delete'), kind: AppButtonKind.dangerSoft, onPressed: () => _delete(context)),
          AppButton(key: const ValueKey('sup-save'), label: context.t('Save'), onPressed: () => _save(context)),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.fixed)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: Text(s.shown, style: tt.titleMedium),
              )
            else ...[
              AppDropdown<String>(
                label: context.t('Shop / supplier'),
                required: true,
                hint: context.t('Select supplier'),
                value: s.sel.isEmpty ? null : s.sel,
                items: [for (final x in s.pickerList) (x.key, x.name), (newSupplierValue, context.t('+ New supplier'))],
                onChanged: (v) => cubit.pick(v ?? ''),
              ),
              if (s.sel == newSupplierValue) ...[
                const SizedBox(height: Space.md),
                SyncedField(fieldKey: const ValueKey('sup-new'), label: context.t('New supplier name'), value: s.name, maxLength: 60, onChanged: cubit.setName),
              ],
              const SizedBox(height: Space.md),
            ],
            if (s.showSummary)
              Container(
                key: const ValueKey('sup-summary'),
                margin: const EdgeInsets.only(bottom: Space.md),
                padding: const EdgeInsets.all(Space.md + 2),
                decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (s.owed > 0)
                      PayLine(context.t('Still to pay'), inr(s.owed), bold: true, color: c.amber)
                    else
                      Text(context.t('Nothing due to {name}', {'name': s.shown}), style: tt.bodyMedium?.copyWith(color: c.muted)),
                    if (cur != null && cur.advance > 0 && s.editing == null) PayLine(context.t('Advance already given'), inr(cur.advance)),
                  ],
                ),
              ),
            SyncedField(
              fieldKey: const ValueKey('sup-amount'),
              label: context.t('Amount paid (₹)'),
              value: s.amount,
              money: true,
              required: true,
              maxLength: 12,
              onChanged: cubit.setAmount,
            ),
            const SizedBox(height: Space.md),
            DateButton(label: context.t('Date'), value: s.date, onPicked: cubit.setDate),
            const SizedBox(height: Space.md),
            SyncedField(fieldKey: const ValueKey('sup-note'), label: context.t('Note (optional)'), value: s.note, maxLength: 300, onChanged: cubit.setNote),
            if (s.liveOk && s.shown.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Space.md),
                child: Text(
                  s.liveLeft > 0
                      ? context.t('Still to pay {amt} after this', {'amt': inr(s.liveLeft)})
                      : s.liveLeft < 0
                      ? context.t('Extra {amt} will be kept as advance', {'amt': inr(-s.liveLeft)})
                      : context.t('Settles the full due'),
                  key: const ValueKey('sup-live'),
                  style: tt.titleSmall?.copyWith(color: s.liveLeft > 0 ? c.amber : c.ok),
                ),
              ),
            if (err != null)
              Padding(
                padding: const EdgeInsets.only(top: Space.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline_rounded, size: 16, color: c.danger),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          err,
                          key: const ValueKey('sup-error'),
                          style: tt.bodySmall?.copyWith(color: c.danger, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
}
