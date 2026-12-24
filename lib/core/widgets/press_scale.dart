import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';

/// Pressed-state micro-interaction: the child shrinks a little while a finger
/// is down. Pure animation lifecycle (no setState); does not consume taps, so
/// wrap an `InkWell` / button with it.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.scale = .97, this.enabled = true});
  final Widget child;
  final double scale;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Motion.fast, reverseDuration: Motion.base);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent _) {
    if (widget.enabled && !Motion.reduced(context)) _c.forward();
  }

  void _up([PointerEvent? _]) => _c.reverse();

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _down,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) => Transform.scale(scale: 1 - (1 - widget.scale) * Motion.ease.transform(_c.value), child: child),
          child: widget.child,
        ),
      );
}
