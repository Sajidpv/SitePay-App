import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import 'press_scale.dart';

/// Look of an [AppButton].
enum AppButtonKind {
  /// Solid emerald (the main action of a screen/sheet).
  primary,

  /// Tonal fill (secondary action).
  secondary,

  /// Outlined.
  outlined,

  /// Text only.
  ghost,

  /// Soft red tint ("Delete").
  dangerSoft,

  /// Solid red (the final confirm of a destructive dialog).
  danger,

  /// Green tint – "+ Payment received".
  moneyIn,

  /// Amber tint – "+ Expense", "+ Pay supplier", "+ Pay employee".
  moneyOut,
}

/// The one button. Min height 48, pressed scale, spinner while [loading]
/// (taps ignored), icon optional, [expand] = full width.
///
/// ```dart
/// AppButton(label: t('Save'), icon: Icons.check_rounded, onPressed: save)
/// AppButton(label: t('Delete'), kind: AppButtonKind.dangerSoft, onPressed: ask)
/// ```
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = AppButtonKind.primary,
    this.loading = false,
    this.expand = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonKind kind;
  final bool loading;
  final bool expand;
  final String? semanticLabel;

  ({Color bg, Color fg, BorderSide? side, List<Color>? grad}) _style(SitePayColors c) {
    switch (kind) {
      case AppButtonKind.primary:
        return (bg: c.accent, fg: c.onAccent, side: null, grad: c.isDark ? const [Color(0xFF5EEAA8), Color(0xFF2FC983)] : const [Color(0xFF177050), Color(0xFF0F5C3F)]);
      case AppButtonKind.secondary:
        return (bg: c.accentSoft, fg: c.accentInk, side: null, grad: null);
      case AppButtonKind.outlined:
        return (bg: Colors.transparent, fg: c.accentInk, side: BorderSide(color: c.inputLine, width: 1.4), grad: null);
      case AppButtonKind.ghost:
        return (bg: Colors.transparent, fg: c.accentInk, side: null, grad: null);
      case AppButtonKind.dangerSoft:
        return (bg: c.badBg, fg: c.cancelText, side: null, grad: null);
      case AppButtonKind.danger:
        return (bg: c.danger, fg: c.isDark ? const Color(0xFF3B0A14) : Colors.white, side: null, grad: null);
      case AppButtonKind.moneyIn:
        return (bg: c.okBg, fg: c.isDark ? c.ok : const Color(0xFF065F3B), side: BorderSide(color: c.ok.withValues(alpha: .25)), grad: null);
      case AppButtonKind.moneyOut:
        return (bg: c.warnBg, fg: c.warnText, side: BorderSide(color: c.amber.withValues(alpha: .28)), grad: null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final st = _style(c);
    final enabled = onPressed != null && !loading;
    final radius = Radii.rMd;
    final textStyle = Theme.of(context).textTheme.labelLarge!.copyWith(color: st.fg);
    final content = AnimatedSwitcher(
      duration: Motion.dur(context, Motion.fast),
      child: loading
          ? SizedBox(key: const ValueKey('spin'), width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: st.fg))
          : Row(
              key: const ValueKey('label'),
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[Icon(icon, size: 20, color: st.fg), const SizedBox(width: Space.sm)],
                Flexible(child: Text(label, style: textStyle, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );
    final deco = BoxDecoration(
      color: st.grad == null ? st.bg : null,
      gradient: st.grad == null ? null : LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: st.grad!),
      borderRadius: radius,
      border: st.side == null ? null : Border.fromBorderSide(st.side!),
      boxShadow: kind == AppButtonKind.primary && enabled ? [BoxShadow(color: c.accent.withValues(alpha: c.isDark ? .35 : .38), blurRadius: 16, spreadRadius: -8, offset: const Offset(0, 8))] : null,
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      onTap: enabled ? onPressed : null,
      child: Opacity(
        opacity: onPressed == null ? .5 : 1,
        child: PressScale(
          enabled: enabled,
          child: DecoratedBox(
            decoration: deco,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: radius,
                onTap: enabled ? onPressed : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: kMinTouch, minWidth: kMinTouch),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: kind == AppButtonKind.ghost ? Space.md : Space.lg, vertical: Space.sm),
                    child: Center(widthFactor: expand ? null : 1, child: content),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round 48px icon button (header actions, close buttons). [tooltip] is also
/// the accessible label.
class AppIconButton extends StatelessWidget {
  const AppIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed, this.filled = false});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        onTap: onPressed,
        child: PressScale(
          child: Material(
            color: filled ? c.accentSoft : Colors.transparent,
            shape: CircleBorder(side: filled ? BorderSide(color: c.line) : BorderSide.none),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: SizedBox(width: kMinTouch, height: kMinTouch, child: Icon(icon, size: 22, color: c.accentInk)),
            ),
          ),
        ),
      ),
    );
  }
}
