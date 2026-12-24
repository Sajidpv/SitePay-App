import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';

/// Entrance animation (fade + 14px rise) with a per-item delay. Wrap each card
/// of a screen: `Stagger(index: 3, child: AppCard(...))`. Plays once, when the
/// widget is first built; instant under reduced motion.
class Stagger extends StatelessWidget {
  const Stagger({super.key, required this.index, required this.child, this.step = const Duration(milliseconds: 55), this.maxSteps = 8});
  final int index;
  final Widget child;
  final Duration step;
  final int maxSteps;

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    final delay = step * (index < maxSteps ? index : maxSteps);
    const dur = Duration(milliseconds: 460);
    final total = delay + dur;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(delay.inMilliseconds / total.inMilliseconds, 1, curve: Motion.ease),
      builder: (context, v, child) => Opacity(opacity: v.clamp(0, 1).toDouble(), child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: child)),
      child: child,
    );
  }
}

/// A column whose children enter one after another.
class StaggeredColumn extends StatelessWidget {
  const StaggeredColumn({super.key, required this.children, this.spacing = 16, this.crossAxisAlignment = CrossAxisAlignment.stretch, this.startIndex = 0});
  final List<Widget> children;
  final double spacing;
  final CrossAxisAlignment crossAxisAlignment;
  final int startIndex;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: crossAxisAlignment,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: spacing),
            Stagger(index: startIndex + i, child: children[i]),
          ],
        ],
      );
}
