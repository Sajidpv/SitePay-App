import 'package:material_ui/material_ui.dart';

import '../theme/sitepay_colors.dart';
import '../utils/number_format_ui.dart';

/// How a money amount is coloured.
enum MoneyTone { normal, income, expense, warn, danger, muted }

/// ₹ amount with Indian grouping and optional tone colouring. Uses tabular
/// figures so columns line up.
class MoneyText extends StatelessWidget {
  const MoneyText(this.amount, {super.key, this.tone = MoneyTone.normal, this.style, this.sign = false, this.textAlign});
  final num amount;
  final MoneyTone tone;
  final TextStyle? style;

  /// Prefix `+` / `−` by the sign of [amount] and show the absolute value.
  final bool sign;
  final TextAlign? textAlign;

  static Color colorFor(SitePayColors c, MoneyTone t) => switch (t) {
        MoneyTone.normal => c.text,
        MoneyTone.income => c.ok,
        MoneyTone.expense => c.amber,
        MoneyTone.warn => c.amber,
        MoneyTone.danger => c.danger,
        MoneyTone.muted => c.muted,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final base = style ?? Theme.of(context).textTheme.titleMedium!;
    final s = sign ? '${amount < 0 ? '−' : '+'}${moneyStr(amount.abs())}' : moneyStr(amount);
    return Text(s, textAlign: textAlign, style: base.copyWith(color: tone == MoneyTone.normal && style?.color != null ? style!.color : colorFor(c, tone), fontFeatures: const [FontFeature.tabularFigures()]));
  }
}
