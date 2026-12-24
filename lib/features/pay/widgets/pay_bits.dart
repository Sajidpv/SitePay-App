import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/press_scale.dart';

/// Small info strip (web `pay-hint`).
class PayHint extends StatelessWidget {
  const PayHint(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.info_outline_rounded, size: 18, color: c.muted),
          ),
          const SizedBox(width: Space.sm),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
        ],
      ),
    );
  }
}

/// Section title with a count: "Wages  2", "Shops & suppliers  1".
class PaySectionTitle extends StatelessWidget {
  const PaySectionTitle({super.key, required this.icon, required this.title, required this.count});
  final IconData icon;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      header: true,
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: c.accentSoft, borderRadius: Radii.rSm),
            child: Icon(icon, size: 18, color: c.accentInk),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(title, style: tt.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Space.md - 2, vertical: 2),
            decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rPill),
            child: Text('$count', style: tt.labelMedium?.copyWith(color: c.muted)),
          ),
        ],
      ),
    );
  }
}

/// Collapsible group header ("Done (3)", "Advance given to shops (1)").
class CollapseHeader extends StatelessWidget {
  const CollapseHeader({super.key, required this.label, required this.open, required this.onTap, this.icon = Icons.check_circle_outline_rounded});
  final String label;
  final bool open;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      expanded: open,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        scale: .99,
        child: Material(
          color: c.tile,
          borderRadius: Radii.rMd,
          child: InkWell(
            borderRadius: Radii.rMd,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: kMinTouch),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.md + 2, vertical: Space.sm),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: c.ok),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Text(label, style: tt.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                    AnimatedRotation(
                      turns: open ? .5 : 0,
                      duration: Motion.dur(context, Motion.base),
                      curve: Motion.ease,
                      child: Icon(Icons.expand_more_rounded, color: c.muted),
                    ),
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

/// Shown when filters hide everything: "Nothing matches these filters" + clear.
class NoMatchBox extends StatelessWidget {
  const NoMatchBox({super.key, required this.onClear});
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xl),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 36, color: c.muted),
          const SizedBox(height: Space.sm),
          Text(
            context.t('Nothing matches these filters'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: c.muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.sm),
          AppButton(label: context.t('Clear filters'), kind: AppButtonKind.ghost, onPressed: onClear),
        ],
      ),
    );
  }
}

/// A line of muted text with a ₹ amount at the right (dialogs, sheets).
class PayLine extends StatelessWidget {
  const PayLine(this.label, this.value, {super.key, this.bold = false, this.color});
  final String label;
  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: tt.bodyMedium?.copyWith(color: c.muted)),
          ),
          const SizedBox(width: Space.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: (bold ? tt.titleSmall : tt.bodyMedium)?.copyWith(
                color: color ?? c.text,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
