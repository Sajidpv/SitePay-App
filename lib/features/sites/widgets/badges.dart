import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/site.dart';

/// Contract / Normal badge.
class SiteTypeBadge extends StatelessWidget {
  const SiteTypeBadge({super.key, required this.isContract});
  final bool isContract;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 3),
      decoration: BoxDecoration(color: isContract ? c.contractBg : c.normalBg, borderRadius: Radii.rPill),
      child: Text(
        context.t(isContract ? 'Contract' : 'Normal'),
        style: tt.labelSmall?.copyWith(color: isContract ? c.contractText : c.normalText, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Active / On hold / Completed / Cancelled pill.
class SiteStatusPill extends StatelessWidget {
  const SiteStatusPill({super.key, required this.status, this.date = ''});
  final String status;
  final String date;

  @override
  Widget build(BuildContext context) {
    final label = context.t(SiteStatus.labelEn[status] ?? 'Active');
    return StatusBadge(date.isNotEmpty && status != SiteStatus.active ? '$label · ${fmtDate(date)}' : label, tone: StatusBadge.toneForSiteStatus(status), dot: true);
  }
}

/// A small colored note box (web `.pend-note`): info / warning / good.
enum NoteTone { info, warn, ok, danger }

class NoteBox extends StatelessWidget {
  const NoteBox(this.text, {super.key, this.tone = NoteTone.info, this.icon});
  final String text;
  final NoteTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final (bg, fg) = switch (tone) {
      NoteTone.info => (c.accentSoft, c.accentInk),
      NoteTone.warn => (c.warnBg, c.warnText),
      NoteTone.ok => (c.okBg, c.ok),
      NoteTone.danger => (c.badBg, c.cancelText),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.md),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.rMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? Icons.info_outline_rounded, size: 18, color: fg),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              text,
              style: tt.bodyMedium?.copyWith(color: fg, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Uppercase-ish section label (web `.sec-label`).
class SecLabel extends StatelessWidget {
  const SecLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.sm, bottom: Space.sm, left: 2),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: context.sp.muted, letterSpacing: .4),
      semanticsLabel: text,
    ),
  );
}

/// label ........ value row used in cards.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow({super.key, required this.label, required this.value, this.valueColor, this.bold = false});
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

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
              style: (bold ? tt.titleSmall : tt.bodyLarge)?.copyWith(color: valueColor ?? c.text, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
  }
}
