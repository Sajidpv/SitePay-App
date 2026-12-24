import 'package:material_ui/material_ui.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';

/// Rounded chip button (allowance presets, "+ Add allowance", "Add").
class AttChip extends StatelessWidget {
  const AttChip({super.key, required this.label, required this.onTap, this.on = false, this.semanticLabel});
  final String label;
  final bool on;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      toggled: on,
      enabled: onTap != null,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: AnimatedContainer(
        duration: Motion.dur(context, Motion.fast),
        decoration: BoxDecoration(
          color: on ? c.accent : c.tile,
          borderRadius: Radii.rPill,
          border: Border.all(color: on ? Colors.transparent : c.inputLine),
        ),
        child: InkWell(
          borderRadius: Radii.rPill,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.md + 2, vertical: Space.sm),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: tt.labelLarge?.copyWith(color: on ? c.onAccent : c.text),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact dropdown pill (per-card site, OT mode, allowance label). A popup
/// menu, so it never toggles the card behind it.
class MiniSelect<T> extends StatelessWidget {
  const MiniSelect({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.semanticLabel,
    this.enabled = true,
    this.maxWidth = 190,
    this.filled = true,
    this.icon,
  });
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T>? onChanged;
  final String semanticLabel;
  final bool enabled;
  final double maxWidth;
  final bool filled;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final cur = items.where((e) => e.$1 == value).firstOrNull;
    final active = enabled && onChanged != null;
    return Semantics(
      container: true,
      button: true,
      enabled: active,
      label: semanticLabel,
      value: cur?.$2,
      excludeSemantics: true,
      child: PopupMenuButton<T>(
        enabled: active,
        tooltip: semanticLabel,
        padding: EdgeInsets.zero,
        position: PopupMenuPosition.under,
        color: c.card,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.rMd,
          side: BorderSide(color: c.line),
        ),
        onSelected: onChanged,
        itemBuilder: (_) => [
          for (final (v, label) in items)
            PopupMenuItem<T>(
              value: v,
              height: kMinTouch,
              child: Row(
                children: [
                  Expanded(
                    child: Text(label, style: tt.bodyLarge?.copyWith(fontWeight: v == value ? FontWeight.w800 : FontWeight.w500)),
                  ),
                  if (v == value) Icon(Icons.check_rounded, size: 18, color: c.accent),
                ],
              ),
            ),
        ],
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth, minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: filled ? c.inputBg : Colors.transparent,
                borderRadius: Radii.rPill,
                border: Border.all(color: c.inputLine),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.md, 5, Space.sm, 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 14, color: c.muted), const SizedBox(width: 4)],
                    Flexible(
                      child: Text(
                        cur?.$2 ?? '',
                        style: tt.bodyMedium?.copyWith(color: active ? c.text : c.muted, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(Icons.expand_more_rounded, size: 18, color: c.muted),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
