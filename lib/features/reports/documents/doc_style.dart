import 'package:flutter/widgets.dart';

import 'doc_model.dart';

/// Fixed light, print-friendly palette and type scale of the formal documents.
/// Independent from the app theme: a PDF is always white paper.
class DocStyle {
  const DocStyle._();

  static const Color paper = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF14201B);
  static const Color muted = Color(0xFF5A6560);
  static const Color line = Color(0xFFD5DBD8);
  static const Color lineStrong = Color(0xFF14201B);
  static const Color tint = Color(0xFFF4F7F5);
  static const Color accent = Color(0xFF0F5C3F); // deep emerald, used sparingly
  static const Color ok = Color(0xFF0F5C3F);
  static const Color warn = Color(0xFF8A5300);
  static const Color danger = Color(0xFF9B1C1C);

  static const String family = 'Manrope';
  static const List<String> fallback = ['NotoSansMalayalam'];

  static TextStyle text({double size = 11.5, FontWeight weight = FontWeight.w500, Color color = ink, double height = 1.5, double? letterSpacing}) => TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    decoration: TextDecoration.none,
  );

  static TextStyle get body => text();
  static TextStyle get small => text(size: 9.5, color: muted);
  static TextStyle get label => text(size: 9.5, weight: FontWeight.w700, color: muted, letterSpacing: .2);
  static TextStyle get heading => text(size: 12.5, weight: FontWeight.w800, height: 1.4);
  static TextStyle get title => text(size: 21, weight: FontWeight.w800, color: accent, height: 1.3, letterSpacing: .6);
  static TextStyle get business => text(size: 16, weight: FontWeight.w800, height: 1.35);

  static Color tone(DocTone t) => switch (t) {
    DocTone.normal => ink,
    DocTone.muted => muted,
    DocTone.ok => ok,
    DocTone.warn => warn,
    DocTone.danger => danger,
    DocTone.strong => ink,
  };

  static TextAlign align(DocAlign a) => switch (a) {
    DocAlign.left => TextAlign.start,
    DocAlign.right => TextAlign.right,
    DocAlign.center => TextAlign.center,
  };

  static Alignment alignment(DocAlign a) => switch (a) {
    DocAlign.left => Alignment.centerLeft,
    DocAlign.right => Alignment.centerRight,
    DocAlign.center => Alignment.center,
  };
}
