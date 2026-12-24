import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/routing/sheet_page.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../viewmodel/receipt_form_cubit.dart';
import '../widgets/badges.dart';
import '../widgets/bound_field.dart';
import '../widgets/choice_chips.dart';
import '../widgets/date_field.dart';

/// `/add/receipt?siteId=&receiptId=&lock=1` – "Payment received" (add / edit).
class ReceiptSheet extends StatelessWidget {
  const ReceiptSheet({super.key, this.siteId, this.receiptId, this.lockSite = false});
  final String? siteId;
  final String? receiptId;
  final bool lockSite;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => ReceiptFormCubit(c.read<SitePayRepository>(), siteId: siteId, receiptId: receiptId, lockSite: lockSite),
    child: _ReceiptView(fallback: siteId != null ? Routes.siteDetail(siteId!) : Routes.home),
  );
}

class _ReceiptView extends StatelessWidget {
  const _ReceiptView({required this.fallback});
  final String fallback;

  @override
  Widget build(BuildContext context) => BlocConsumer<ReceiptFormCubit, ReceiptFormState>(
    listenWhen: (a, b) => !a.saved && b.saved,
    listener: (context, s) => closeRoute(context, fallback: fallback),
    builder: (context, s) {
      final cubit = context.read<ReceiptFormCubit>();
      final c = context.sp;
      final editing = cubit.editing != null;
      return AppSheet(
        title: context.t(editing ? 'Edit payment' : 'Payment received'),
        leadingIcon: Icons.south_west_rounded,
        actions: [
          AppButton(
            label: context.t('Cancel'),
            kind: AppButtonKind.outlined,
            onPressed: () => closeRoute(context, fallback: fallback),
          ),
          AppButton(label: context.t('Save'), icon: Icons.check_rounded, kind: AppButtonKind.moneyIn, onPressed: cubit.save),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!s.siteLocked) ...[
              AppDropdown<String>(
                label: context.t('Site'),
                value: s.siteId.isEmpty ? null : s.siteId,
                hint: context.t('Choose a site.'),
                required: true,
                items: s.sites,
                onChanged: (v) => cubit.setSite(v ?? ''),
              ),
              const SizedBox(height: Space.md),
            ] else if (s.sites.any((x) => x.$1 == s.siteId))
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: Text(s.sites.firstWhere((x) => x.$1 == s.siteId).$2, style: Theme.of(context).textTheme.titleMedium),
              ),
            ChoiceChips<String>(
              semanticLabel: context.t('Payment kind'),
              value: s.kind,
              options: [('contract', context.t(s.isContractSite ? 'Contract payment' : 'Work payment')), ('extra', context.t('Extra (material/expenses refund)'))],
              onChanged: cubit.setKind,
            ),
            const SizedBox(height: Space.sm),
            if (s.pendNote.isNotEmpty)
              NoteBox(
                s.pendNote,
                tone: s.pendTone == 1
                    ? NoteTone.warn
                    : s.pendTone == 2
                    ? NoteTone.ok
                    : NoteTone.info,
              ),
            const SizedBox(height: Space.xs),
            Text(
              s.kind == 'extra' ? context.t('Money the client paid back for expenses you charged them. It reduces "To recover".') : context.t('Normal payment for the work.'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.muted),
            ),
            const SizedBox(height: Space.md),
            BoundField(
              fieldKey: const Key('receipt-amount'),
              label: context.t('Amount (₹)'),
              value: s.amount,
              money: true,
              required: true,
              onChanged: cubit.setAmount,
              errorText: _amountError(context, s),
            ),
            const SizedBox(height: Space.md),
            DateField(label: context.t('Date'), value: s.date, onChanged: cubit.setDate, errorText: s.error == 'Pick a date.' ? context.t(s.error!) : null),
            const SizedBox(height: Space.md),
            BoundField(label: context.t('Note'), value: s.note, maxLength: 300, onChanged: cubit.setNote),
            if (s.error != null && s.error != 'Pick a date.' && !_isAmountError(s.error!)) ...[
              const SizedBox(height: Space.md),
              NoteBox(context.t(s.error!), tone: NoteTone.danger, icon: Icons.error_outline_rounded),
            ],
          ],
        ),
      );
    },
  );

  static bool _isAmountError(String e) => e == 'Enter an amount greater than 0.';
  static String? _amountError(BuildContext context, ReceiptFormState s) => s.error != null && _isAmountError(s.error!) ? context.t(s.error!) : null;
}
