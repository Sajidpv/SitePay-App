import 'package:material_ui/material_ui.dart';

import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/animated_count.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/staggered_list.dart';

/// One number tile of a summary: a count or a ₹ amount.
class MetricSpec {
  const MetricSpec(this.label, this.value, {this.money = true, this.tone = MoneyTone.normal, this.full = false, this.id});

  /// Translated label.
  final String label;
  final num value;

  /// `false` = plain count ("3 employees").
  final bool money;
  final MoneyTone tone;

  /// Spans both columns.
  final bool full;

  /// Stable key for tests (`ValueKey('tile-$id')`).
  final String? id;
}

/// Two tiles per row (one when [MetricSpec.full]), equal heights, staggered
/// entrance, rolling numbers.
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.tiles, this.startIndex = 0});
  final List<MetricSpec> tiles;
  final int startIndex;

  @override
  Widget build(BuildContext context) {
    final rows = <List<MetricSpec>>[];
    List<MetricSpec>? open;
    for (final t in tiles) {
      if (t.full) {
        open = null;
        rows.add([t]);
      } else if (open == null) {
        open = [t];
        rows.add(open);
      } else {
        open.add(t);
        open = null;
      }
    }
    var i = startIndex;
    return Column(
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) const SizedBox(height: Space.md),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var k = 0; k < rows[r].length; k++) ...[
                  if (k > 0) const SizedBox(width: Space.md),
                  Expanded(
                    child: Stagger(index: i++, child: MetricTile(rows[r][k])),
                  ),
                ],
                if (rows[r].length == 1 && !rows[r][0].full) ...[const SizedBox(width: Space.md), const Expanded(child: SizedBox())],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile(this.spec, {super.key});
  final MetricSpec spec;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final big = tt.titleLarge!.copyWith(color: MoneyText.colorFor(c, spec.tone));
    return Container(
      key: spec.id == null ? null : ValueKey('tile-${spec.id}'),
      padding: const EdgeInsets.all(Space.md + 2),
      decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(spec.label, style: tt.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: Space.xs),
          AnimatedCount(value: spec.value, format: spec.money ? AnimatedCount.money : (n) => n.toInt().toString(), style: big),
        ],
      ),
    );
  }
}

/// Small heading above a block ("By site", "Attendance history").
class BlockTitle extends StatelessWidget {
  const BlockTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.lg, bottom: Space.sm),
    child: Row(
      children: [
        Expanded(
          child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
        ),
        ?trailing,
      ],
    ),
  );
}

/// "label ........ value" line of a card.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key, this.valueStyle});
  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(label, style: tt.bodyMedium?.copyWith(color: context.sp.muted)),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            flex: 5,
            child: Text(value, textAlign: TextAlign.end, style: valueStyle ?? tt.titleSmall),
          ),
        ],
      ),
    );
  }
}

/// Muted explanatory line.
class MutedText extends StatelessWidget {
  const MutedText(this.text, {super.key, this.textAlign});
  final String text;
  final TextAlign? textAlign;
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: textAlign,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.sp.muted),
  );
}

/// Modal bottom sheet on the ROOT navigator (covers the bottom navigation).
Future<T?> showStaffSheet<T>(BuildContext context, {required WidgetBuilder builder}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: false,
  backgroundColor: Colors.transparent,
  barrierColor: context.sp.scrim,
  builder: builder,
);
