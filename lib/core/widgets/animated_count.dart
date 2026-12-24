import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';
import '../utils/js_compat.dart';
import '../utils/number_format.dart';

/// Rolling number: counts up from 0 on first show and from the old value
/// whenever [value] changes. Reduced motion → instant.
///
/// `AnimatedCount(value: 59000, format: inr)` → `₹59,000`.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({super.key, required this.value, this.format = _plain, this.style, this.duration = Motion.chart, this.textAlign, this.maxLines = 1});
  final num value;
  final String Function(num) format;
  final TextStyle? style;
  final Duration duration;
  final TextAlign? textAlign;
  final int maxLines;

  static String _plain(num n) => formatIndian(n);

  /// Currency formatter for `format:`.
  static String money(num n) => inr(n);

  @override
  Widget build(BuildContext context) {
    final s = (style ?? Theme.of(context).textTheme.titleMedium!).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final d = Motion.dur(context, duration);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: d,
      curve: Motion.ease,
      builder: (context, v, _) {
        // at the end of the animation show the exact value (r2 rounding, no drift)
        final shown = (v - value).abs() < 0.0001 ? value.toDouble() : jsRound(v).toDouble();
        return Text(format(shown), style: s, textAlign: textAlign, maxLines: maxLines, overflow: TextOverflow.ellipsis, semanticsLabel: format(value));
      },
    );
  }
}
