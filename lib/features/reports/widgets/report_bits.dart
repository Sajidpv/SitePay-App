import 'package:material_ui/material_ui.dart';

import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/animated_count.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/money_text.dart';

/// Two-column grid of label / value tiles (numbers roll up).
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.tiles});
  final List<StatItem> tiles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, cs) {
      const gap = Space.sm;
      final w = (cs.maxWidth - gap) / 2;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final x in tiles) SizedBox(width: w, child: _Tile(x))],
      );
    },
  );
}

class StatItem {
  const StatItem(this.label, this.value, {this.tone = MoneyTone.normal, this.text, this.keyName, this.onTap});
  final String label;
  final num value;
  final MoneyTone tone;

  /// Shown instead of a ₹ amount (counts, "3 of 5").
  final String? text;
  final String? keyName;
  final VoidCallback? onTap;
}

class _Tile extends StatelessWidget {
  const _Tile(this.x);
  final StatItem x;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final big = tt.titleMedium!.copyWith(color: MoneyText.colorFor(c, x.tone), fontWeight: FontWeight.w800);
    return Semantics(
      container: true,
      child: Material(
        color: c.tile,
        borderRadius: Radii.rMd,
        child: InkWell(
          key: x.keyName == null ? null : ValueKey(x.keyName),
          borderRadius: Radii.rMd,
          onTap: x.onTap,
          child: Padding(
            padding: const EdgeInsets.all(Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(x.label, style: tt.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: Space.xs),
                if (x.text != null) Text(x.text!, style: big, maxLines: 3, overflow: TextOverflow.ellipsis) else AnimatedCount(value: x.value, format: AnimatedCount.money, style: big),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One figure of a [MetricRow]: small label over a value.
class Metric {
  const Metric(this.label, this.value, {this.tone = MoneyTone.normal, this.bold = false});
  final String label;
  final String value;
  final MoneyTone tone;
  final bool bold;
}

/// A tappable card: title (+ trailing badge) over a wrapping grid of figures.
/// Wraps instead of overflowing, so Malayalam labels fit at 360 px.
class MetricRow extends StatelessWidget {
  const MetricRow({super.key, required this.title, required this.metrics, this.trailing, this.subtitle, this.onTap, this.footer, this.emphasize = false, this.rowKey});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Metric> metrics;
  final VoidCallback? onTap;
  final Widget? footer;

  /// The total row: accent surface.
  final bool emphasize;
  final Key? rowKey;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(title, style: tt.titleSmall, maxLines: 3, overflow: TextOverflow.ellipsis)),
            if (trailing != null) ...[const SizedBox(width: Space.sm), Flexible(child: Align(alignment: Alignment.topRight, child: trailing!))],
          ],
        ),
        if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(subtitle!, style: tt.bodySmall)),
        if (metrics.isNotEmpty) ...[
          const SizedBox(height: Space.sm),
          LayoutBuilder(
            builder: (context, cs) {
              final cols = cs.maxWidth >= 420 ? 4 : 3;
              final w = (cs.maxWidth - Space.sm * (cols - 1)) / cols;
              return Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  for (final m in metrics)
                    SizedBox(
                      width: w,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.label, style: tt.labelSmall?.copyWith(color: c.muted), maxLines: 2, overflow: TextOverflow.ellipsis),
                          Text(m.value, style: tt.bodyMedium?.copyWith(fontWeight: m.bold ? FontWeight.w800 : FontWeight.w600, color: MoneyText.colorFor(c, m.tone)), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
        if (footer != null) ...[const SizedBox(height: Space.sm), footer!],
      ],
    );
    return Padding(
      key: rowKey,
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: AppCard(tint: emphasize ? c.accentSoft : null, onTap: onTap, padding: const EdgeInsets.all(Space.md), child: body),
    );
  }
}

/// `Title` + muted period / filter lines at the top of a report.
class ReportHeader extends StatelessWidget {
  const ReportHeader({super.key, required this.title, required this.period, required this.filterText});
  final String title;
  final String period;
  final String filterText;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: tt.titleMedium)),
        if (period.isNotEmpty) Text(period, style: tt.bodySmall),
        if (filterText.isNotEmpty) Text(filterText, style: tt.bodySmall),
      ],
    );
  }
}
