import 'package:material_ui/material_ui.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';

/// Thin animated progress bar (web `TapeBar`): grows to [fraction] once.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.fraction, this.color, this.height = 8, this.semanticLabel});
  final double fraction;
  final Color? color;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    return Semantics(
      label: semanticLabel,
      value: '${(f * 100).round()}%',
      child: ClipRRect(
        borderRadius: Radii.rPill,
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: c.track)),
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: f),
                  duration: Motion.dur(context, Motion.slow),
                  curve: Motion.ease,
                  builder: (_, v, _) => FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: v,
                    child: ColoredBox(color: color ?? c.accent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
