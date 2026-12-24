import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';
import '../theme/sitepay_colors.dart';

/// Counter bubble on a nav icon: hidden at 0, `99+` cap, pops in/out.
class NavBadge extends StatelessWidget {
  const NavBadge({super.key, required this.count, this.tone = NavBadgeTone.amber});
  final int count;
  final NavBadgeTone tone;

  /// Text shown for [count].
  static String label(int n) => n > 99 ? '99+' : '$n';

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final bg = tone == NavBadgeTone.amber ? const Color(0xFFB45309) : c.danger;
    return AnimatedScale(
      scale: count > 0 ? 1 : 0,
      duration: Motion.dur(context, Motion.base),
      curve: Curves.easeOutBack,
      child: count <= 0
          ? const SizedBox.shrink()
          : Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(9), border: Border.all(color: c.navBg, width: 1.5)),
              child: Text(label(count), style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.white, fontSize: 10.5, height: 1.1, fontWeight: FontWeight.w800)),
            ),
    );
  }
}

enum NavBadgeTone { amber, red }
