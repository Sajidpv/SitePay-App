import 'package:material_ui/material_ui.dart';

import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import 'animated_count.dart';
import 'money_text.dart';

/// Label over a big amount: the tiles of summaries and reports.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.tone = MoneyTone.normal, this.onTap, this.text, this.animate = true});
  final String label;
  final num value;
  final MoneyTone tone;
  final VoidCallback? onTap;

  /// Show this text instead of a ₹ amount (counts, "3 days").
  final String? text;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final big = tt.titleLarge!.copyWith(color: MoneyText.colorFor(c, tone));
    final body = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(label, style: tt.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
      const SizedBox(height: Space.xs),
      if (text != null) Text(text!, style: big) else if (animate) AnimatedCount(value: value, format: AnimatedCount.money, style: big) else MoneyText(value, tone: tone, style: big),
    ]);
    return Semantics(
      container: true,
      button: onTap != null,
      child: Material(
        color: c.tile,
        borderRadius: Radii.rMd,
        child: InkWell(
          borderRadius: Radii.rMd,
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(Space.md + 2), child: body),
        ),
      ),
    );
  }
}
