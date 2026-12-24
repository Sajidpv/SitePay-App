import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/toast.dart';
import '../../../data/models/business_details.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../sites/widgets/bound_field.dart';
import '../viewmodel/business_details_cubit.dart';

/// Optional details printed in the letterhead of quotations, receipts and
/// reports. Empty = the documents show only their title.
Future<void> showBusinessDetailsSheet(BuildContext context) {
  final cubit = BusinessDetailsCubit(context.read<SitePayRepository>());
  return showAppSheet<void>(
    context,
    title: context.t('Business details'),
    subtitle: context.t('Shown at the top of quotations, receipts and reports (optional).'),
    icon: Icons.business_rounded,
    builder: (_) => BlocProvider.value(value: cubit, child: const _Form()),
    actions: [
      AppButton(label: context.t('Cancel'), kind: AppButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
      AppButton(
        key: const ValueKey('business-save'),
        label: context.t('Save'),
        icon: Icons.check_rounded,
        onPressed: () {
          cubit.save();
          Navigator.of(context).pop();
          AppToast.success(context, context.t('Saved'));
        },
      ),
    ],
  ).whenComplete(cubit.close);
}

class _Form extends StatelessWidget {
  const _Form();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BusinessDetailsCubit>();
    return BlocBuilder<BusinessDetailsCubit, BusinessDetails>(
      builder: (context, s) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BoundField(fieldKey: const ValueKey('business-name'), label: context.t('Business name'), value: s.name, onChanged: cubit.setName, maxLength: 80, hint: 'SitePay'),
          const SizedBox(height: Space.md),
          BoundField(fieldKey: const ValueKey('business-phone'), label: context.t('Phone'), value: s.phone, onChanged: cubit.setPhone, maxLength: 30, keyboardType: TextInputType.phone),
          const SizedBox(height: Space.md),
          BoundField(fieldKey: const ValueKey('business-address'), label: context.t('Address'), value: s.address, onChanged: cubit.setAddress, maxLength: 200, maxLines: 3, minLines: 2),
          const SizedBox(height: Space.md),
          BoundField(fieldKey: const ValueKey('business-reg'), label: context.t('GSTIN / registration (optional)'), value: s.registration, onChanged: cubit.setRegistration, maxLength: 80),
          const SizedBox(height: Space.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(label: context.t('Clear details'), kind: AppButtonKind.ghost, onPressed: cubit.clear),
          ),
        ],
      ),
    );
  }
}
