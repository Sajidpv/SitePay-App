import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sitepay/core/theme/app_theme.dart';
import 'package:sitepay/core/theme/sitepay_colors.dart';

double _lum(Color c) {
  double f(double v) => v <= .03928 ? v / 12.92 : math.pow((v + .055) / 1.055, 2.4).toDouble();
  return .2126 * f(c.r) + .7152 * f(c.g) + .0722 * f(c.b);
}

Color _over(Color fg, Color bg) => Color.alphaBlend(fg, bg);

double contrast(Color fg, Color bg) {
  final f = _over(fg, bg);
  final a = _lum(f), b = _lum(bg);
  return (math.max(a, b) + .05) / (math.min(a, b) + .05);
}

void main() {
  test('light + dark ThemeData carry the SitePayColors extension and the web tokens', () {
    expect(AppTheme.light.extension<SitePayColors>(), SitePayColors.light);
    expect(AppTheme.dark.extension<SitePayColors>(), SitePayColors.dark);
    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.dark.brightness, Brightness.dark);
    expect(SitePayColors.light.bg, const Color(0xFFEEF6F2));
    expect(SitePayColors.dark.bg, const Color(0xFF0A1A16));
    expect(SitePayColors.light.accent, const Color(0xFF0F5C3F));
    expect(SitePayColors.dark.accent, const Color(0xFF4ADE9A));
    expect(AppTheme.light.colorScheme.primary, SitePayColors.light.accent);
    expect(AppTheme.dark.textTheme.bodyMedium!.fontFamily, 'Manrope');
    expect(AppTheme.dark.textTheme.bodyMedium!.fontFamilyFallback, contains('NotoSansMalayalam'));
  });

  test('lerp blends two palettes (theme animation) and copyWith is stable', () {
    final mid = SitePayColors.light.lerp(SitePayColors.dark, .5);
    expect(mid.bg, Color.lerp(SitePayColors.light.bg, SitePayColors.dark.bg, .5));
    expect(SitePayColors.light.lerp(null, .5), SitePayColors.light);
    expect(SitePayColors.light.copyWith(), SitePayColors.light);
  });

  for (final dark in [false, true]) {
    final c = dark ? SitePayColors.dark : SitePayColors.light;
    group('contrast ≥ 4.5 (${dark ? 'dark' : 'light'})', () {
      final pairs = <String, (Color, Color)>{
        'text on bg': (c.text, c.bg),
        'text on card': (c.text, c.card),
        'muted on card': (c.muted, c.card),
        'muted on bg': (c.muted, c.bg),
        'muted on tile': (c.muted, c.tile),
        'accent on card': (c.accent, c.card),
        'onAccent on accent': (c.onAccent, c.accent),
        'danger on card': (c.danger, c.card),
        'amber on card': (c.amber, c.card),
        'ok on card': (c.ok, c.card),
        'warnText on warn banner': (c.warnText, _over(c.warnBg, c.card)),
        'cancelText on badBg': (c.cancelText, _over(c.badBg, c.card)),
        'holdText on hold': (c.holdText, _over(c.holdBg, c.card)),
        'doneText on done': (c.doneText, _over(c.doneBg, c.card)),
        'contractText on contract': (c.contractText, _over(c.contractBg, c.card)),
        'normalText on normal': (c.normalText, _over(c.normalBg, c.card)),
        'accentInk on accentSoft': (c.accentInk, _over(c.accentSoft, c.card)),
        'toast': (c.toastText, c.toastBg),
        'white on heroA': (Colors.white, c.heroA),
        'white on heroB': (Colors.white, c.heroB),
        'white on heroC': (Colors.white, c.heroC),
        'onHeroMuted on heroA': (c.onHeroMuted, c.heroA),
        'onHeroMuted on heroB': (c.onHeroMuted, c.heroB),
        'onHeroMuted on heroC': (c.onHeroMuted, c.heroC),
        // the drifting glow (12 % of heroGlow) lightens the surface at its centre
        'onHeroMuted on glow-lit heroA': (c.onHeroMuted, _over(c.heroGlow.withValues(alpha: .12), c.heroA)),
        'onHeroMuted on glow-lit heroB': (c.onHeroMuted, _over(c.heroGlow.withValues(alpha: .12), c.heroB)),
        'nav label muted on navBg': (c.muted, c.navBg),
        'accent on navBg': (c.accent, _over(c.accentSoft, c.navBg)),
        'white on badge': (Colors.white, const Color(0xFFB45309)),
      };
      pairs.forEach((name, p) {
        test(name, () => expect(contrast(p.$1, p.$2), greaterThanOrEqualTo(4.5), reason: name));
      });
    });
  }
}
