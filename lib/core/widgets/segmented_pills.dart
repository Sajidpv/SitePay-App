import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';

/// Pill segmented control (web `home-range`, `lang-seg`): "This month | All
/// time", "EN | മലയാളം". The selected pill slides.
class SegmentedPills<T> extends StatelessWidget {
  const SegmentedPills({super.key, required this.value, required this.options, required this.onChanged, this.semanticLabel, this.expand = false});
  final T value;

  /// `(value, label)` in order.
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final String? semanticLabel;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final idx = options.indexWhere((e) => e.$1 == value);
    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: c.segBg, borderRadius: Radii.rPill, border: Border.all(color: c.isDark ? c.line : Colors.transparent)),
        child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, children: [
          for (var i = 0; i < options.length; i++)
            Flexible(
              fit: expand ? FlexFit.tight : FlexFit.loose,
              child: Semantics(
                button: true,
                selected: i == idx,
                label: options[i].$2,
                excludeSemantics: true,
                onTap: () => onChanged(options[i].$1),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(options[i].$1),
                  child: AnimatedContainer(
                    duration: Motion.dur(context, Motion.base),
                    curve: Motion.ease,
                    constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                    // expand (fixed share of the width): tighter padding so two long Malayalam labels still fit at 360 px
                    padding: EdgeInsets.symmetric(horizontal: expand ? Space.sm : Space.lg),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: i == idx ? c.accent : Colors.transparent, borderRadius: Radii.rPill),
                    child: AnimatedDefaultTextStyle(
                      duration: Motion.dur(context, Motion.base),
                      style: tt.labelLarge!.copyWith(color: i == idx ? c.onAccent : c.muted),
                      child: Text(options[i].$2, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

