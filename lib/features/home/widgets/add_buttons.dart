import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';

/// Quick actions: the prominent "+ Quotation / Estimate" button and the four
/// money buttons. Each opens its sheet route (owned by the sites / pay /
/// estimates features).
class HomeActions extends StatelessWidget {
  const HomeActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(label: context.t('+ Quotation / Estimate'), icon: Icons.request_quote_rounded, expand: true, onPressed: () => context.push(Routes.newEstimate())),
        const SizedBox(height: Space.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AppButton(
                  label: context.t('+ Payment received'),
                  icon: Icons.south_west_rounded,
                  kind: AppButtonKind.moneyIn,
                  onPressed: () => context.push(Routes.addReceipt()),
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: AppButton(label: context.t('+ Expense'), icon: Icons.north_east_rounded, kind: AppButtonKind.moneyOut, onPressed: () => context.push(Routes.addExpense())),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AppButton(
                  label: context.t('+ Pay supplier'),
                  icon: Icons.storefront_rounded,
                  kind: AppButtonKind.moneyOut,
                  onPressed: () => context.push(Routes.paySupplier()),
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: AppButton(label: context.t('+ Pay employee'), icon: Icons.person_rounded, kind: AppButtonKind.moneyOut, onPressed: () => context.push(Routes.payEmployee())),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
