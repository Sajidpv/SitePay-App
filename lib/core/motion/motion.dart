/// Motion rules (DESIGN.md §Motion): one easing curve, three durations,
/// everything collapses to zero when the OS asks for reduced motion.
library;

import 'package:material_ui/material_ui.dart';

class Motion {
  Motion._();

  /// Web `--ease: cubic-bezier(.22,1,.36,1)` – a soft "expo out".
  static const Curve ease = Cubic(.22, 1, .36, 1);
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration base = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 520);
  static const Duration chart = Duration(milliseconds: 900);

  /// Ambient, endlessly repeating decoration (hero card drift). Tests switch
  /// this off in `test/flutter_test_config.dart` so `pumpAndSettle` can finish.
  static bool ambientEnabled = true;

  /// True when the user asked the OS for reduced motion.
  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d] or zero when motion is reduced.
  static Duration dur(BuildContext context, [Duration d = base]) => reduced(context) ? Duration.zero : d;

  /// Is endless ambient motion allowed here?
  static bool ambient(BuildContext context) => ambientEnabled && !reduced(context);
}
