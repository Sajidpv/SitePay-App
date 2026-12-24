/// The SitePay palette as a [ThemeExtension]: `context.sp.accent` etc.
/// Values are ported 1:1 from the web `theme.css` (light + dark).
library;

import 'package:material_ui/material_ui.dart';

@immutable
class SitePayColors extends ThemeExtension<SitePayColors> {
  const SitePayColors({
    required this.brightness,
    required this.bg,
    required this.bgTop,
    required this.bgBottom,
    required this.text,
    required this.muted,
    required this.line,
    required this.card,
    required this.tile,
    required this.accent,
    required this.accentStrong,
    required this.accentInk,
    required this.accentSoft,
    required this.onAccent,
    required this.ok,
    required this.danger,
    required this.amber,
    required this.okBg,
    required this.badBg,
    required this.warnBg,
    required this.warnText,
    required this.contractBg,
    required this.contractText,
    required this.normalBg,
    required this.normalText,
    required this.holdBg,
    required this.holdText,
    required this.doneBg,
    required this.doneText,
    required this.cancelBg,
    required this.cancelText,
    required this.moneyIn,
    required this.moneyOut,
    required this.track,
    required this.heroA,
    required this.heroB,
    required this.heroC,
    required this.heroGlow,
    required this.segBg,
    required this.navBg,
    required this.inputBg,
    required this.inputLine,
    required this.scrim,
    required this.toastBg,
    required this.toastText,
    required this.shadow,
  });

  final Brightness brightness;
  final Color bg, bgTop, bgBottom, text, muted, line, card, tile;
  final Color accent, accentStrong, accentInk, accentSoft, onAccent;
  final Color ok, danger, amber, okBg, badBg, warnBg, warnText;
  final Color contractBg, contractText, normalBg, normalText;
  final Color holdBg, holdText, doneBg, doneText, cancelBg, cancelText;

  /// Money in (green) / money out (amber) for bars and tints.
  final Color moneyIn, moneyOut, track;

  /// Deep-emerald hero gradient stops + the soft light that drifts over it.
  final Color heroA, heroB, heroC, heroGlow;
  final Color segBg, navBg, inputBg, inputLine, scrim, toastBg, toastText, shadow;

  bool get isDark => brightness == Brightness.dark;

  static const SitePayColors light = SitePayColors(
    brightness: Brightness.light,
    bg: Color(0xFFEEF6F2),
    bgTop: Color(0xFFE4F3EC),
    bgBottom: Color(0xFFF3F8F5),
    text: Color(0xFF10241C),
    muted: Color(0xFF4B6257),
    line: Color(0x1A104630),
    card: Color(0xFFFFFFFF),
    tile: Color(0xFFF3F9F6),
    accent: Color(0xFF0F5C3F),
    accentStrong: Color(0xFF166A4A),
    accentInk: Color(0xFF0B4A32),
    accentSoft: Color(0x170F5C3F),
    onAccent: Color(0xFFFFFFFF),
    ok: Color(0xFF0B7A4B),
    danger: Color(0xFFC21F3A),
    amber: Color(0xFF94560A),
    okBg: Color(0x2110965A),
    badBg: Color(0x1ADC2646),
    warnBg: Color(0x24D97706),
    warnText: Color(0xFF744103),
    contractBg: Color(0x1C0F5C3F),
    contractText: Color(0xFF0B4A32),
    normalBg: Color(0x17284638),
    normalText: Color(0xFF33493F),
    holdBg: Color(0x24D97706),
    holdText: Color(0xFF744103),
    doneBg: Color(0x1F2563EB),
    doneText: Color(0xFF1E4FB8),
    cancelBg: Color(0x1ADC2646),
    cancelText: Color(0xFFA3182F),
    moneyIn: Color(0xFF1FA56A),
    moneyOut: Color(0xFFE0A020),
    track: Color(0x1A0F5C3F),
    heroA: Color(0xFF177050),
    heroB: Color(0xFF0F5C3F),
    heroC: Color(0xFF0A4631),
    heroGlow: Color(0xFF6EE7B0),
    segBg: Color(0xFFE3EFE9),
    navBg: Color(0xFFFFFFFF),
    inputBg: Color(0xFFF6FAF8),
    inputLine: Color(0x29104630),
    scrim: Color(0x66081E16),
    toastBg: Color(0xFF10241C),
    toastText: Color(0xFFFFFFFF),
    shadow: Color(0x2E0F5C3F),
  );

  static const SitePayColors dark = SitePayColors(
    brightness: Brightness.dark,
    bg: Color(0xFF0A1A16),
    bgTop: Color(0xFF0C1F19),
    bgBottom: Color(0xFF08150F),
    text: Color(0xFFE8F5EE),
    muted: Color(0xFF9DB5AA),
    line: Color(0x1FA0E6C8),
    card: Color(0xFF11261F),
    tile: Color(0xFF163029),
    accent: Color(0xFF4ADE9A),
    accentStrong: Color(0xFF2FA36B),
    accentInk: Color(0xFF9AF0C6),
    accentSoft: Color(0x244ADE9A),
    onAccent: Color(0xFF05241A),
    ok: Color(0xFF4ADE9A),
    danger: Color(0xFFFF8A9B),
    amber: Color(0xFFFBBF4A),
    okBg: Color(0x294ADE9A),
    badBg: Color(0x29FF7891),
    warnBg: Color(0x29FBBF4A),
    warnText: Color(0xFFFCD68A),
    contractBg: Color(0x294ADE9A),
    contractText: Color(0xFF8CF0BF),
    normalBg: Color(0x1FA0E6C8),
    normalText: Color(0xFFC4DBD0),
    holdBg: Color(0x29FBBF4A),
    holdText: Color(0xFFFCD68A),
    doneBg: Color(0x2E60A5FA),
    doneText: Color(0xFFA8CDFF),
    cancelBg: Color(0x29FF7891),
    cancelText: Color(0xFFFFB0BE),
    moneyIn: Color(0xFF34D399),
    moneyOut: Color(0xFFFBBF4A),
    track: Color(0x29A0E6C8),
    // Dark hero: lifted so the card reads as a distinct emerald surface on the
    // near-black forest background (user request: fix hero colour in dark mode).
    heroA: Color(0xFF186F50),
    heroB: Color(0xFF135C42),
    heroC: Color(0xFF0D4533),
    heroGlow: Color(0xFF6EE7B0),
    segBg: Color(0xFF0E211B),
    navBg: Color(0xFF0F211B),
    inputBg: Color(0xFF0D1F19),
    inputLine: Color(0x2EA0E6C8),
    scrim: Color(0x9E020A07),
    toastBg: Color(0xFFE8F5EE),
    toastText: Color(0xFF06241A),
    shadow: Color(0x99000000),
  );

  /// Text colour for content on the hero gradient (both themes).
  Color get onHero => const Color(0xFFFFFFFF);
  Color get onHeroMuted => const Color(0xF2FFFFFF);

  LinearGradient get heroGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [heroA, heroB, heroC],
        stops: const [0, .55, 1],
      );

  LinearGradient get pageGradient =>
      LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [bgTop, bg, bgBottom], stops: const [0, .38, 1]);

  /// Soft elevation used by cards.
  List<BoxShadow> get cardShadow => isDark
      ? const [BoxShadow(color: Color(0x59000000), blurRadius: 3, offset: Offset(0, 1)), BoxShadow(color: Color(0x66000000), blurRadius: 24, spreadRadius: -8, offset: Offset(0, 10))]
      : [
          const BoxShadow(color: Color(0x0D0F5C3F), blurRadius: 2, offset: Offset(0, 1)),
          BoxShadow(color: shadow.withValues(alpha: .13), blurRadius: 26, spreadRadius: -10, offset: const Offset(0, 10)),
        ];

  List<Color> get _all => [
        bg, bgTop, bgBottom, text, muted, line, card, tile, accent, accentStrong, accentInk, accentSoft, onAccent, ok, danger, amber,
        okBg, badBg, warnBg, warnText, contractBg, contractText, normalBg, normalText, holdBg, holdText, doneBg, doneText, cancelBg,
        cancelText, moneyIn, moneyOut, track, heroA, heroB, heroC, heroGlow, segBg, navBg, inputBg, inputLine, scrim, toastBg,
        toastText, shadow,
      ];

  static SitePayColors _from(Brightness b, List<Color> c) => SitePayColors(
        brightness: b, bg: c[0], bgTop: c[1], bgBottom: c[2], text: c[3], muted: c[4], line: c[5], card: c[6], tile: c[7],
        accent: c[8], accentStrong: c[9], accentInk: c[10], accentSoft: c[11], onAccent: c[12], ok: c[13], danger: c[14],
        amber: c[15], okBg: c[16], badBg: c[17], warnBg: c[18], warnText: c[19], contractBg: c[20], contractText: c[21],
        normalBg: c[22], normalText: c[23], holdBg: c[24], holdText: c[25], doneBg: c[26], doneText: c[27], cancelBg: c[28],
        cancelText: c[29], moneyIn: c[30], moneyOut: c[31], track: c[32], heroA: c[33], heroB: c[34], heroC: c[35],
        heroGlow: c[36], segBg: c[37], navBg: c[38], inputBg: c[39], inputLine: c[40], scrim: c[41], toastBg: c[42],
        toastText: c[43], shadow: c[44],
      );

  @override
  SitePayColors copyWith() => this;

  @override
  SitePayColors lerp(ThemeExtension<SitePayColors>? other, double t) {
    if (other is! SitePayColors) return this;
    final a = _all, b = other._all;
    return _from(t < .5 ? brightness : other.brightness, [for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i], t)!]);
  }
}

extension SitePayColorsContext on BuildContext {
  /// The SitePay palette of the current theme.
  SitePayColors get sp => Theme.of(this).extension<SitePayColors>() ?? SitePayColors.light;
}
