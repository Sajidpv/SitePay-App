import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../viewmodel/site_form_cubit.dart';
import '../widgets/badges.dart';
import '../widgets/bound_field.dart';
import '../widgets/choice_chips.dart';
import '../widgets/cubit_sheet.dart';

/// Add / edit site sheet. Returns the saved site (null when cancelled).
Future<Site?> showSiteFormSheet(BuildContext context, {Site? site}) => showCubitSheet<Site>(context, (_) => SiteFormSheet(site: site));

class SiteFormSheet extends StatelessWidget {
  const SiteFormSheet({super.key, this.site});
  final Site? site;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => SiteFormCubit(c.read<SitePayRepository>(), site: site),
    child: const _SiteFormView(),
  );
}

class _SiteFormView extends StatelessWidget {
  const _SiteFormView();

  Future<void> _save(BuildContext context) async {
    final cubit = context.read<SiteFormCubit>();
    final r = cubit.submit();
    if (r == SiteSubmit.needsConfirm) {
      final n = cubit.state.confirmExpenses;
      final ok = await ConfirmDialog.show(
        context,
        title: context.t('Change materials setting?'),
        confirmLabel: context.t('Change setting'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(cubit.confirmBody()),
            const SizedBox(height: Space.sm),
            Text(cubit.confirmDetail(n), style: TextStyle(color: context.sp.muted)),
          ],
        ),
      );
      if (ok) {
        cubit.submit(confirmed: true);
      } else {
        cubit.dismissConfirm();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SiteFormCubit>();
    return BlocConsumer<SiteFormCubit, SiteFormState>(
      listenWhen: (a, b) => a.saved != b.saved && b.saved != null,
      listener: (context, s) => Navigator.of(context).pop(s.saved),
      builder: (context, s) {
        final c = context.sp;
        return AppSheet(
          title: context.t(cubit.isEdit ? 'Edit site' : 'Add site'),
          actions: [
            AppButton(label: context.t('Cancel'), kind: AppButtonKind.outlined, onPressed: () => Navigator.of(context).pop()),
            AppButton(label: context.t('Save'), icon: Icons.check_rounded, onPressed: () => _save(context)),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BoundField(
                fieldKey: const Key('site-name'),
                label: context.t('Site name'),
                value: s.name,
                required: true,
                maxLength: 80,
                onChanged: cubit.setName,
                textInputAction: TextInputAction.next,
                errorText: s.errorField == SiteField.name ? context.t(s.error!) : null,
              ),
              const SizedBox(height: Space.md),
              ChoiceChips<String>(
                semanticLabel: context.t('Type'),
                value: s.type,
                options: [('contract', context.t('Contract')), ('normal', context.t('Normal'))],
                onChanged: cubit.setType,
              ),
              const SizedBox(height: Space.md),
              if (s.isContract) ...[
                BoundField(
                  fieldKey: const Key('site-amount'),
                  label: context.t('Contract amount (₹)'),
                  value: s.amount,
                  money: true,
                  required: true,
                  onChanged: cubit.setAmount,
                  errorText: s.errorField == SiteField.amount ? context.t(s.error!) : null,
                ),
                const SizedBox(height: Space.md),
                Text(context.t('Materials included in contract price?'), style: Theme.of(context).textTheme.labelMedium?.copyWith(color: c.muted)),
                const SizedBox(height: Space.sm),
                ChoiceChips<bool>(value: s.materialIncluded, options: [(true, context.t('Yes')), (false, context.t('No'))], onChanged: cubit.setMaterialIncluded),
                const SizedBox(height: Space.xs),
                Text(
                  context.t('Yes: material you buy is your cost. No: material is charged to the client.'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.muted),
                ),
                const SizedBox(height: Space.md),
              ],
              if (cubit.isEdit) ...[NoteBox(context.t('Changing the materials setting does not change expenses you already recorded.')), const SizedBox(height: Space.md)],
              BoundField(label: context.t('Client name (optional)'), value: s.clientName, maxLength: 80, onChanged: cubit.setClientName, textInputAction: TextInputAction.next),
              const SizedBox(height: Space.md),
              BoundField(
                label: context.t('Client phone (optional)'),
                value: s.clientPhone,
                maxLength: 20,
                keyboardType: TextInputType.phone,
                onChanged: cubit.setClientPhone,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: Space.md),
              BoundField(label: context.t('Location / notes (optional)'), value: s.location, maxLength: 300, maxLines: 3, minLines: 2, onChanged: cubit.setLocation),
            ],
          ),
        );
      },
    );
  }
}
