import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../domain/suppliers.dart';
import '../viewmodel/to_pay_cubit.dart';

/// A shop we still owe (or paid ahead, [advance]) – web `SupDueCard`. Tap the
/// card for the ledger, "Pay ₹x" for the payment form.
class SupplierDueCard extends StatelessWidget {
  const SupplierDueCard({super.key, required this.row, required this.dates, required this.onLedger, required this.onPay, this.advance = false});
  final SupplierRow row;
  final SupDates dates;
  final VoidCallback onLedger;
  final VoidCallback onPay;
  final bool advance;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final bits = advance
        ? [
            context.t('Paid {paid} of {credit} bought on credit', {'paid': inr(row.paid), 'credit': inr(row.credit)}),
          ]
        : [
            if (dates.oldest.isNotEmpty) context.t('Oldest unpaid: {date}', {'date': fmtDate(dates.oldest)}),
            if (dates.last.isNotEmpty) context.t('Last purchase: {date}', {'date': fmtDate(dates.last)}),
          ];
    final amount = advance ? row.advance : row.still;
    return DecoratedBox(
      key: ValueKey('sup-card-${row.key}'),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: Radii.rLg,
        border: Border.all(color: !advance ? c.amber.withValues(alpha: .45) : (c.isDark ? c.line : Colors.transparent)),
        boxShadow: c.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PressScale(
              scale: .99,
              child: Semantics(
                button: true,
                label: '${context.t('Open supplier ledger')}: ${row.name}',
                excludeSemantics: true,
                onTap: onLedger,
                child: InkWell(
                  key: ValueKey('sup-open-${row.key}'),
                  borderRadius: Radii.rMd,
                  onTap: onLedger,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: c.accentSoft, shape: BoxShape.circle),
                        child: Icon(Icons.storefront_rounded, size: 20, color: c.accentInk),
                      ),
                      const SizedBox(width: Space.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(row.name, style: tt.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                            for (final b in bits) Text(b, style: tt.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      const SizedBox(width: Space.sm),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 130),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              advance ? context.t('Advance paid') : context.t('Still to pay'),
                              style: tt.labelSmall?.copyWith(color: c.muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                inr(amount),
                                key: ValueKey('sup-amt-${row.key}'),
                                style: tt.titleLarge?.copyWith(color: advance ? c.ok : c.amber, fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()]),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: Space.md),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: AppButton(
                    label: advance ? context.t('Pay supplier') : context.t('Pay {amt}', {'amt': inr(row.still)}),
                    icon: Icons.account_balance_wallet_rounded,
                    kind: advance ? AppButtonKind.secondary : AppButtonKind.primary,
                    expand: true,
                    onPressed: onPay,
                  ),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  flex: 2,
                  child: AppButton(label: context.t('Ledger'), kind: AppButtonKind.secondary, expand: true, onPressed: onLedger),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Staff member with nothing left to pay but money paid in the period.
class PaidOnlyTile extends StatelessWidget {
  const PaidOnlyTile({super.key, required this.name, required this.amount, required this.onTap});
  final String name;
  final double amount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: name,
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        scale: .985,
        child: Material(
          color: c.card,
          borderRadius: Radii.rLg,
          child: InkWell(
            key: ValueKey('paid-only-$name'),
            borderRadius: Radii.rLg,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.all(Space.md + 2),
              decoration: BoxDecoration(
                borderRadius: Radii.rLg,
                border: Border.all(color: c.line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: c.okBg, shape: BoxShape.circle),
                    child: Icon(Icons.check_rounded, size: 20, color: c.ok),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: tt.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(context.t('Paid'), style: tt.bodySmall?.copyWith(color: c.ok)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(context.t('Paid this period'), style: tt.labelSmall?.copyWith(color: c.muted)),
                      Text(inr(amount), style: tt.titleSmall),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
