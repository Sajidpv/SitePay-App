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
import '../../../data/models/money.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../viewmodel/expense_form_cubit.dart';
import '../widgets/badges.dart';
import '../widgets/bound_field.dart';
import '../widgets/choice_chips.dart';
import '../widgets/date_field.dart';

/// `/add/expense?siteId=&expenseId=&lock=1` – "Add expense" (add / edit).
class ExpenseSheet extends StatelessWidget {
  const ExpenseSheet({super.key, this.siteId, this.expenseId, this.lockSite = false});
  final String? siteId;
  final String? expenseId;
  final bool lockSite;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => ExpenseFormCubit(c.read<SitePayRepository>(), siteId: siteId, expenseId: expenseId, lockSite: lockSite),
    child: _ExpenseView(fallback: siteId != null ? Routes.siteDetail(siteId!) : Routes.home),
  );
}

class _ExpenseView extends StatelessWidget {
  const _ExpenseView({required this.fallback});
  final String fallback;

  static const _amountErr = 'Enter an amount greater than 0.';
  static const _dateErr = 'Pick a date.';
  static const _supErr = 'Enter the shop / supplier name for a credit purchase.';

  @override
  Widget build(BuildContext context) => BlocConsumer<ExpenseFormCubit, ExpenseFormState>(
    listenWhen: (a, b) => !a.saved && b.saved,
    listener: (context, s) => closeRoute(context, fallback: fallback),
    builder: (context, s) {
      final cubit = context.read<ExpenseFormCubit>();
      final c = context.sp;
      final tt = Theme.of(context).textTheme;
      final editing = cubit.editing != null;
      final credit = s.payMode == 'credit';
      return AppSheet(
        title: context.t(editing ? 'Edit expense' : 'Add expense'),
        leadingIcon: Icons.north_east_rounded,
        actions: [
          AppButton(
            label: context.t('Cancel'),
            kind: AppButtonKind.outlined,
            onPressed: () => closeRoute(context, fallback: fallback),
          ),
          AppButton(label: context.t('Save'), icon: Icons.check_rounded, kind: AppButtonKind.moneyOut, onPressed: cubit.save),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!s.siteLocked) ...[
              AppDropdown<String>(label: context.t('Site'), value: s.siteId, items: [('', context.t('General (no site)')), ...s.sites], onChanged: (v) => cubit.setSite(v ?? '')),
              const SizedBox(height: Space.md),
            ] else
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: Text(s.sites.where((x) => x.$1 == s.siteId).map((x) => x.$2).firstOrNull ?? '', style: tt.titleMedium),
              ),
            Text(context.t('Category'), style: tt.labelMedium?.copyWith(color: c.muted)),
            const SizedBox(height: Space.sm),
            ChoiceChips<String>(value: s.category, options: [for (final k in ExpCat.keys) (k, context.t(ExpCat.labelEn[k]!))], onChanged: cubit.setCategory),
            const SizedBox(height: Space.md),
            BoundField(
              fieldKey: const Key('expense-amount'),
              label: context.t('Amount (₹)'),
              value: s.amount,
              money: true,
              required: true,
              onChanged: cubit.setAmount,
              errorText: s.error == _amountErr ? context.t(_amountErr) : null,
            ),
            const SizedBox(height: Space.md),
            DateField(label: context.t('Date'), value: s.date, onChanged: cubit.setDate, errorText: s.error == _dateErr ? context.t(_dateErr) : null),
            const SizedBox(height: Space.md),
            BoundField(label: context.t('Note'), value: s.note, maxLength: 300, onChanged: cubit.setNote),
            const SizedBox(height: Space.md),
            BoundField(
              fieldKey: const Key('expense-supplier'),
              label: context.t(credit ? 'Shop / supplier' : 'Shop / supplier (optional)'),
              value: s.supplier,
              required: credit,
              maxLength: 60,
              onChanged: cubit.setSupplier,
              errorText: s.error == _supErr ? context.t(_supErr) : null,
            ),
            if (s.supplierSuggestions.isNotEmpty) ...[
              const SizedBox(height: Space.sm),
              ChoiceChips<String>(
                scroll: true,
                semanticLabel: context.t('Known shops'),
                value: '',
                options: [for (final n in s.supplierSuggestions) (n, n)],
                onChanged: cubit.setSupplier,
              ),
            ],
            const SizedBox(height: Space.md),
            Text(context.t('Paid by'), style: tt.labelMedium?.copyWith(color: c.muted)),
            const SizedBox(height: Space.sm),
            ChoiceChips<String>(value: s.payMode, options: [('cash', context.t('Cash')), ('credit', context.t('Credit'))], onChanged: cubit.setPayMode),
            const SizedBox(height: Space.xs),
            Text(credit ? context.t('You will owe this to the shop until you pay it.') : context.t('Paid in cash at the time.'), style: tt.bodySmall?.copyWith(color: c.muted)),
            if (s.hasSite) ...[const SizedBox(height: Space.md), _BillableSwitch(on: s.billable, onChanged: cubit.setBillable)],
            const SizedBox(height: Space.sm),
            Text(s.hint, style: tt.bodySmall?.copyWith(color: c.muted)),
            if (s.error != null && ![_amountErr, _dateErr, _supErr].contains(s.error)) ...[
              const SizedBox(height: Space.md),
              NoteBox(context.t(s.error!), tone: NoteTone.danger, icon: Icons.error_outline_rounded),
            ],
          ],
        ),
      );
    },
  );
}

class _BillableSwitch extends StatelessWidget {
  const _BillableSwitch({required this.on, required this.onChanged});
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      toggled: on,
      label: context.t('Charge to client (recover)'),
      child: InkWell(
        borderRadius: Radii.rMd,
        onTap: () => onChanged(!on),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
          decoration: BoxDecoration(
            color: on ? c.warnBg : c.tile,
            borderRadius: Radii.rMd,
            border: Border.all(color: on ? c.amber.withValues(alpha: .4) : c.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(context.t('Charge to client'), style: tt.titleSmall),
                    Text(context.t(on ? 'Charge to client (recover)' : 'Included in contract (our cost)'), style: tt.bodySmall?.copyWith(color: c.muted)),
                  ],
                ),
              ),
              Switch(value: on, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
