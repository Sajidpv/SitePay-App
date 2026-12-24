import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../motion/motion.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import '../utils/number_format.dart';
import 'animated_count.dart';

/// One slice of a [DonutChart].
class ChartSlice {
  const ChartSlice(this.label, this.value, this.color);
  final String label;
  final double value;
  final Color color;
}

/// Donut + legend (name, amount, %). Sweeps in on first show; reduced motion →
/// static. [centerLabel] defaults to "Total".
class DonutChart extends StatelessWidget {
  const DonutChart({super.key, required this.slices, this.total, this.size = 132, this.centerLabel, this.semanticLabel});
  final List<ChartSlice> slices;

  /// Centre figure (defaults to the sum of the slices).
  final double? total;
  final double size;
  final String? centerLabel;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final list = slices.where((s) => s.value > 0).toList();
    final sum = list.fold<double>(0, (a, s) => a + s.value);
    if (sum <= 0) return const SizedBox.shrink();
    final tot = (total ?? 0) > 0 ? total! : sum;
    final chart = SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Motion.dur(context, Motion.chart),
          curve: Motion.ease,
          builder: (_, v, _) => CustomPaint(size: Size.square(size), painter: _DonutPainter(list, sum, v, c.track, size * .15)),
        ),
        Padding(
          padding: EdgeInsets.all(size * .2),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(centerLabel ?? context.t('Total'), style: tt.bodySmall, maxLines: 1),
            FittedBox(fit: BoxFit.scaleDown, child: AnimatedCount(value: tot, format: AnimatedCount.money, style: tt.titleSmall)),
          ]),
        ),
      ]),
    );
    final legend = Column(mainAxisSize: MainAxisSize.min, children: [
      for (final s in list)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: s.color, shape: BoxShape.circle)),
            const SizedBox(width: Space.sm),
            Expanded(child: Text(s.label, style: tt.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: Space.sm),
            Text(inr(s.value), style: tt.labelLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
            SizedBox(width: 44, child: Text('${_pct(s.value, sum)}%', textAlign: TextAlign.right, style: tt.bodySmall)),
          ]),
        ),
    ]);
    return Semantics(
      container: true,
      label: semanticLabel ?? list.map((s) => '${s.label} ${inr(s.value)}').join(', '),
      child: LayoutBuilder(builder: (context, cs) {
        final narrow = cs.maxWidth < 420;
        return narrow
            ? Column(children: [chart, const SizedBox(height: Space.md), legend])
            : Row(crossAxisAlignment: CrossAxisAlignment.center, children: [chart, const SizedBox(width: Space.lg), Expanded(child: legend)]);
      }),
    );
  }

  static int _pct(double a, double b) => b > 0 ? (a / b * 100).round() : 0;
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.slices, this.sum, this.progress, this.track, this.stroke);
  final List<ChartSlice> slices;
  final double sum;
  final double progress;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final base = Paint()..style = PaintingStyle.stroke..strokeWidth = stroke..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    var start = -math.pi / 2;
    final gap = slices.length > 1 ? .035 : 0.0;
    for (final s in slices) {
      final sweep = (s.value / sum) * math.pi * 2 * progress;
      if (sweep <= 0) continue;
      final p = Paint()..style = PaintingStyle.stroke..strokeWidth = stroke..color = s.color..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, start, math.max(0.001, sweep - gap * progress), false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter o) => o.progress != progress || o.sum != sum || o.slices != slices;
}

/// A bar of a [BarChart].
class BarDatum {
  const BarDatum({required this.label, required this.value, this.top, this.bottom, this.highlight = false});

  /// Under the bar ("17").
  final String label;
  final double value;

  /// Above the bar (value text, only if given).
  final String? top;

  /// Second line under the label (people present).
  final String? bottom;
  final bool highlight;
}

/// Vertical bars that grow from the baseline (labour per day).
class BarChart extends StatelessWidget {
  const BarChart({super.key, required this.data, this.height = 150, required this.semanticLabel});
  final List<BarDatum> data;
  final double height;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final max = data.fold<double>(0, (m, d) => math.max(m, d.value));
    final dense = data.length > 12;
    return Semantics(
      container: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          key: ValueKey(data.length),
          tween: Tween(begin: 0, end: 1),
          duration: Motion.dur(context, Motion.chart),
          curve: Motion.ease,
          builder: (_, grow, _) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final d in data)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: dense ? 1 : 3),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(height: 16, child: d.top == null ? null : FittedBox(fit: BoxFit.scaleDown, child: Text(d.top!, style: tt.labelSmall?.copyWith(color: c.muted)))),
                    SizedBox(
                      height: height,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: max > 0 && d.value > 0 ? math.max(.03, d.value / max) * grow : 0,
                          widthFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: d.highlight ? [c.moneyIn, c.accentStrong] : [c.moneyIn.withValues(alpha: .85), c.moneyIn.withValues(alpha: .45)]),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(height: 18, child: FittedBox(fit: BoxFit.scaleDown, child: Text(d.label, style: tt.labelSmall?.copyWith(color: d.highlight ? c.accentInk : c.muted, fontWeight: d.highlight ? FontWeight.w800 : FontWeight.w600)))),
                    if (d.bottom != null)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                        decoration: BoxDecoration(color: c.accentSoft, borderRadius: Radii.rPill),
                        child: Text(d.bottom!, style: tt.labelSmall?.copyWith(color: c.accentInk)),
                      ),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// One row of an [HBarList].
class HBarRow {
  const HBarRow({required this.label, required this.value, required this.valueText, this.trailing, this.onTap, this.color});
  final String label;
  final double value;
  final String valueText;

  /// Right of the label (profit/loss pill).
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? color;
}

/// Horizontal bar rows (sites by spending, wages paid vs to pay). Bars fill
/// on first show.
class HBarList extends StatelessWidget {
  const HBarList({super.key, required this.rows, this.max, this.compact = false});
  final List<HBarRow> rows;

  /// Scale (default: the largest row).
  final double? max;

  /// Label on the left of the bar (single line rows) instead of above it.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final m = max ?? rows.fold<double>(0, (a, r) => math.max(a, r.value));
    Widget bar(HBarRow r) => TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: m > 0 && r.value > 0 ? math.max(.03, r.value / m) : 0),
          duration: Motion.dur(context, Motion.chart),
          curve: Motion.ease,
          builder: (_, f, _) => ClipRRect(
            borderRadius: Radii.rPill,
            child: Container(
              height: 10,
              color: c.track,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: f.clamp(0, 1).toDouble(),
                heightFactor: 1,
                child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [(r.color ?? c.moneyOut), (r.color ?? c.moneyOut).withValues(alpha: .7)]))),
              ),
            ),
          ),
        );
    return Column(children: [
      for (final r in rows)
        InkWell(
          borderRadius: Radii.rMd,
          onTap: r.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.sm),
              child: compact
                  ? Row(children: [
                      SizedBox(width: 110, child: Text(r.label, style: tt.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      Expanded(child: bar(r)),
                      const SizedBox(width: Space.md),
                      Text(r.valueText, style: tt.labelLarge),
                    ])
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(r.label, style: tt.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        if (r.trailing != null) r.trailing!,
                      ]),
                      const SizedBox(height: 6),
                      Row(children: [Expanded(child: bar(r)), const SizedBox(width: Space.md), Text(r.valueText, style: tt.labelLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]))]),
                    ]),
            ),
          ),
        ),
    ]);
  }
}
