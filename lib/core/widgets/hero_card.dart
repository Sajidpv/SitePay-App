import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';

/// The memorable element: a deep-emerald gradient card with a slow drifting
/// light and a fine static grain. Children are laid out on top; use
/// `context.sp.onHero` for text colours.
///
/// Motion: the glow orbits over ~16 s (ambient, off under reduced motion and in
/// tests via `Motion.ambientEnabled`). Optional [onTap] makes it a button.
class HeroCard extends StatefulWidget {
  const HeroCard({super.key, required this.child, this.padding = const EdgeInsets.all(Space.lg), this.onTap, this.semanticLabel});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<HeroCard> createState() => _HeroCardState();
}

class _HeroCardState extends State<HeroCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 16));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final on = Motion.ambient(context) && TickerMode.valuesOf(context).enabled;
    if (on && !_c.isAnimating) {
      _c.repeat();
    } else if (!on && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final r = Radii.rLg;
    Widget body = Padding(padding: widget.padding, child: widget.child);
    if (widget.onTap != null) body = InkWell(borderRadius: r, onTap: widget.onTap, child: body);
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: r,
          boxShadow: [BoxShadow(color: (c.isDark ? Colors.black : c.accent).withValues(alpha: c.isDark ? .55 : .5), blurRadius: 28, spreadRadius: -12, offset: const Offset(0, 14))],
        ),
        child: ClipRRect(
          borderRadius: r,
          child: Stack(children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: _HeroPainter(c, _c)),
              ),
            ),
            Material(type: MaterialType.transparency, child: body),
          ]),
        ),
      ),
    );
  }
}

class _HeroPainter extends CustomPainter {
  _HeroPainter(this.c, this.t) : super(repaint: t);
  final SitePayColors c;
  final Animation<double> t;

  static final List<Offset> _grain = () {
    final r = math.Random(7);
    return List.generate(420, (_) => Offset(r.nextDouble(), r.nextDouble()));
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = c.heroGradient.createShader(rect));
    final a = t.value * math.pi * 2;
    // drifting glow
    final g1 = Offset(size.width * (.78 + .12 * math.cos(a)), size.height * (.1 + .25 * math.sin(a)));
    canvas.drawCircle(g1, size.shortestSide * 1.0, Paint()..shader = RadialGradient(colors: [c.heroGlow.withValues(alpha: .12), c.heroGlow.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: g1, radius: size.shortestSide * 1.0)));
    final g2 = Offset(size.width * (.1 + .1 * math.sin(a * 1.0 + 1)), size.height * (.95 - .2 * math.cos(a)));
    canvas.drawCircle(g2, size.shortestSide * .8, Paint()..shader = RadialGradient(colors: [const Color(0xFF000000).withValues(alpha: .22), const Color(0xFF000000).withValues(alpha: 0)]).createShader(Rect.fromCircle(center: g2, radius: size.shortestSide * .8)));
    // grain
    final p = Paint()..color = Colors.white.withValues(alpha: .06);
    for (final o in _grain) {
      canvas.drawRect(Rect.fromLTWH(o.dx * size.width, o.dy * size.height, 1.2, 1.2), p);
    }
    // hairline highlight on the top edge
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 1), Paint()..color = Colors.white.withValues(alpha: .18));
  }

  @override
  bool shouldRepaint(covariant _HeroPainter old) => old.c != c;
}
