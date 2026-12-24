/// Material 3 [ThemeData] for SitePay (light + dark) built from [SitePayColors].
library;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

import 'sitepay_colors.dart';
import 'tokens.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(SitePayColors.light);
  static ThemeData get dark => _build(SitePayColors.dark);

  /// Deliberate type scale: Manrope for Latin, Noto Sans Malayalam as the
  /// per-glyph fallback (so numbers/₹ stay Manrope while Malayalam renders in
  /// Noto). Malayalam needs generous leading, hence height 1.4 everywhere.
  static TextTheme textTheme(SitePayColors c) {
    TextStyle s(double size, FontWeight w, {double? ls, Color? color, double h = 1.4}) => TextStyle(
          fontFamily: AppFonts.latin,
          fontFamilyFallback: AppFonts.fallback,
          fontSize: size,
          fontWeight: w,
          height: h,
          letterSpacing: ls,
          color: color ?? c.text,
        );
    return TextTheme(
      displayLarge: s(40, FontWeight.w800, ls: -1, h: 1.15),
      displayMedium: s(34, FontWeight.w800, ls: -.8, h: 1.2),
      displaySmall: s(28, FontWeight.w800, ls: -.5, h: 1.2),
      headlineLarge: s(26, FontWeight.w800, ls: -.4, h: 1.25),
      headlineMedium: s(22, FontWeight.w800, ls: -.3, h: 1.3),
      headlineSmall: s(20, FontWeight.w800, ls: -.2, h: 1.3),
      titleLarge: s(18, FontWeight.w800),
      titleMedium: s(16, FontWeight.w700),
      titleSmall: s(14, FontWeight.w700),
      bodyLarge: s(16, FontWeight.w500),
      bodyMedium: s(15, FontWeight.w500),
      bodySmall: s(13, FontWeight.w500, color: c.muted),
      labelLarge: s(15, FontWeight.w700),
      labelMedium: s(13, FontWeight.w700),
      labelSmall: s(11.5, FontWeight.w700, ls: .2),
    );
  }

  static ThemeData _build(SitePayColors c) {
    final dark = c.isDark;
    final scheme = ColorScheme(
      brightness: c.brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: c.accentSoft,
      onPrimaryContainer: c.accentInk,
      secondary: c.accentStrong,
      onSecondary: Colors.white,
      secondaryContainer: c.tile,
      onSecondaryContainer: c.text,
      tertiary: c.amber,
      onTertiary: dark ? const Color(0xFF2A1B00) : Colors.white,
      error: c.danger,
      onError: dark ? const Color(0xFF3B0A14) : Colors.white,
      errorContainer: c.badBg,
      onErrorContainer: c.cancelText,
      surface: c.card,
      onSurface: c.text,
      onSurfaceVariant: c.muted,
      surfaceContainerLowest: c.bg,
      surfaceContainerLow: c.tile,
      surfaceContainer: c.card,
      surfaceContainerHigh: c.tile,
      surfaceContainerHighest: c.segBg,
      outline: c.inputLine,
      outlineVariant: c.line,
      shadow: Colors.black,
      scrim: c.scrim,
      inverseSurface: c.toastBg,
      onInverseSurface: c.toastText,
      inversePrimary: c.accentInk,
    );
    final text = textTheme(c);
    return ThemeData(
      useMaterial3: true,
      brightness: c.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      textTheme: text,
      primaryTextTheme: text,
      fontFamily: AppFonts.latin,
      fontFamilyFallback: AppFonts.fallback,
      extensions: <ThemeExtension<dynamic>>[c],
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: c.text, size: 22),
      appBarTheme: AppBarTheme(backgroundColor: c.bg, foregroundColor: c.text, elevation: 0, scrolledUnderElevation: 0, titleTextStyle: text.titleLarge),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
      }),
      dialogTheme: DialogThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: Radii.rLg, side: BorderSide(color: c.line)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg + 4))),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.inputBg,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
        hintStyle: text.bodyMedium?.copyWith(color: c.muted.withValues(alpha: .8)),
        border: OutlineInputBorder(borderRadius: Radii.rMd, borderSide: BorderSide(color: c.inputLine)),
        enabledBorder: OutlineInputBorder(borderRadius: Radii.rMd, borderSide: BorderSide(color: c.inputLine)),
        focusedBorder: OutlineInputBorder(borderRadius: Radii.rMd, borderSide: BorderSide(color: c.accent, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: Radii.rMd, borderSide: BorderSide(color: c.danger)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: Radii.rMd, borderSide: BorderSide(color: c.danger, width: 2)),
        errorStyle: text.bodySmall?.copyWith(color: c.danger, fontWeight: FontWeight.w600),
      ),
      snackBarTheme: SnackBarThemeData(backgroundColor: c.toastBg, contentTextStyle: text.bodyMedium?.copyWith(color: c.toastText), behavior: SnackBarBehavior.floating),
      textSelectionTheme: TextSelectionThemeData(cursorColor: c.accent, selectionColor: c.accent.withValues(alpha: .28), selectionHandleColor: c.accent),
      tooltipTheme: TooltipThemeData(decoration: BoxDecoration(color: c.toastBg, borderRadius: Radii.rSm), textStyle: text.bodySmall?.copyWith(color: c.toastText)),
      scrollbarTheme: ScrollbarThemeData(thumbColor: WidgetStatePropertyAll(c.muted.withValues(alpha: .35))),
    );
  }
}
