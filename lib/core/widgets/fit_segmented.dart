import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';

/// Segmented pills (same look as the shared `SegmentedPills`) whose labels
/// shrink to fit, so four tabs / three counts fit at 360 px, also in Malayalam.
class FitSegmented<T> extends StatelessWidget {
  const FitSegmented({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.semanticLabel,
    this.keyPrefix = 'seg',
  });
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final String? semanticLabel;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    // Natural label widths drive the flex, so every label shrinks by the same
    // factor (uniform text size) instead of each one fitting its own cell.
    final style = tt.labelLarge!;
    final scaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    final flexes = [
      for (final (_, label) in options)
        (TextPainter(
              text: TextSpan(text: label, style: style),
              textDirection: dir,
              textScaler: scaler,
              maxLines: 1,
            )..layout()).width.ceil() +
            2 * Space.xs.toInt(),
    ];
    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: c.segBg,
          borderRadius: Radii.rPill,
          border: Border.all(color: c.isDark ? c.line : Colors.transparent),
        ),
        child: Row(
          children: [
            for (var i = 0; i < options.length; i++)
              Expanded(
                flex: flexes[i],
                child: Builder(
                  builder: (context) {
                    final (v, label) = options[i];
                    return Semantics(
                      button: true,
                      selected: v == value,
                      label: label,
                      excludeSemantics: true,
                      onTap: () => onChanged(v),
                      child: GestureDetector(
                        key: ValueKey('$keyPrefix-${v is Enum ? v.name : v}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(v),
                        child: AnimatedContainer(
                          duration: Motion.dur(context, Motion.base),
                          curve: Motion.ease,
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.xs,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: v == value ? c.accent : Colors.transparent,
                            borderRadius: Radii.rPill,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: AnimatedDefaultTextStyle(
                              duration: Motion.dur(context, Motion.base),
                              style: tt.labelLarge!.copyWith(
                                color: v == value ? c.onAccent : c.muted,
                              ),
                              child: Text(label, maxLines: 1),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
