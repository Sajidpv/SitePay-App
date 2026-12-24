import 'package:material_ui/material_ui.dart';

import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';

/// Semantic colour families for pills.
enum PillTone { neutral, accent, ok, warn, danger, info, cancelled }

/// Small rounded label: site status (Active green / Completed teal-blue /
/// On hold amber / Cancelled red), "Contract", "Credit", "Paid"…
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.tone = PillTone.neutral, this.icon, this.dot = false});
  final String label;
  final PillTone tone;
  final IconData? icon;

  /// Leading coloured dot (status lists).
  final bool dot;

  /// Site status key (`active|onhold|completed|cancelled`) → tone.
  static PillTone toneForSiteStatus(String s) => switch (s) {
        'active' => PillTone.ok,
        'onhold' => PillTone.warn,
        'completed' => PillTone.info,
        'cancelled' => PillTone.cancelled,
        _ => PillTone.neutral,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final (bg, fg) = switch (tone) {
      PillTone.neutral => (c.normalBg, c.normalText),
      PillTone.accent => (c.contractBg, c.contractText),
      PillTone.ok => (c.okBg, c.isDark ? c.ok : const Color(0xFF0A6A40)),
      PillTone.warn => (c.holdBg, c.holdText),
      PillTone.danger => (c.badBg, c.cancelText),
      PillTone.info => (c.doneBg, c.doneText),
      PillTone.cancelled => (c.cancelBg, c.cancelText),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.md - 2, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.rPill),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (dot) ...[Container(width: 7, height: 7, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)), const SizedBox(width: 6)],
        if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
        Flexible(child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg, fontSize: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}

/// Profit / loss pill used on site rows ("Profit ₹11,325" / "Loss ₹1,700").
class PlPill extends StatelessWidget {
  const PlPill({super.key, required this.text, required this.profit});
  final String text;
  final bool profit;
  @override
  Widget build(BuildContext context) => StatusBadge(text, tone: profit ? PillTone.ok : PillTone.danger);
}
