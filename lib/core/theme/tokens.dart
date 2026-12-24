/// Design tokens that are not colours (see DESIGN.md).
library;

import 'package:material_ui/material_ui.dart';

/// Spacing scale – use ONLY these (8 / 12 / 16 / 24 rhythm).
class Space {
  Space._();
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Horizontal page gutter.
  static const double page = 16;

  /// Content never grows wider than this on desktop / tablet (centred).
  static const double maxContent = 720;
}

/// Corner radii (web `--r-lg/md/sm`).
class Radii {
  Radii._();
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 22;
  static const double pill = 999;
  static BorderRadius get rSm => BorderRadius.circular(sm);
  static BorderRadius get rMd => BorderRadius.circular(md);
  static BorderRadius get rLg => BorderRadius.circular(lg);
  static BorderRadius get rPill => BorderRadius.circular(pill);
}

/// Minimum touch target (WCAG 2.5.5 / Material: 48).
const double kMinTouch = 48;

/// Font families bundled in `assets/fonts` (no runtime fetching).
class AppFonts {
  AppFonts._();
  static const String latin = 'Manrope';
  static const String malayalam = 'NotoSansMalayalam';
  static const List<String> fallback = [malayalam];
}
