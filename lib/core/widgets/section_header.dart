import 'package:material_ui/material_ui.dart';

import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';

/// Icon tile + title (+ optional subtitle) + optional trailing widget – the
/// heading of every card ("Where the money went").
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.icon, this.subtitle, this.trailing});
  final String title;
  final IconData? icon;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: c.accentSoft, borderRadius: Radii.rSm),
            child: Icon(icon, size: 20, color: c.accentInk),
          ),
          const SizedBox(width: Space.md),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(title, style: tt.titleMedium)),
              if (subtitle != null) Text(subtitle!, style: tt.bodySmall),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: Space.sm), trailing!],
      ],
    );
  }
}
