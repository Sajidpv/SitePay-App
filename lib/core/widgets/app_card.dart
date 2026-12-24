import 'package:material_ui/material_ui.dart';

import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import 'press_scale.dart';

/// Surface card: white / forest, 22px radius, soft emerald shadow. With
/// [onTap] it becomes a pressable, accessible button card.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.lg),
    this.onTap,
    this.semanticLabel,
    this.tint,
    this.margin,
    this.outlined = false,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// Replace the surface colour (e.g. [SitePayColors.warnBg] for a banner).
  final Color? tint;
  final EdgeInsetsGeometry? margin;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final r = Radii.rLg;
    Widget body = Padding(padding: padding, child: child);
    if (onTap != null) {
      body = InkWell(borderRadius: r, onTap: onTap, child: body);
    }
    Widget card = DecoratedBox(
      decoration: BoxDecoration(
        color: tint ?? c.card,
        borderRadius: r,
        border: Border.all(color: outlined || c.isDark ? c.line : Colors.transparent),
        boxShadow: outlined ? null : c.cardShadow,
      ),
      child: Material(type: MaterialType.transparency, borderRadius: r, clipBehavior: Clip.antiAlias, child: body),
    );
    if (onTap != null) {
      card = PressScale(scale: .985, child: Semantics(button: true, label: semanticLabel, child: card));
    }
    return margin == null ? card : Padding(padding: margin!, child: card);
  }
}
