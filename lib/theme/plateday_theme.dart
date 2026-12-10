import 'package:material_ui/material_ui.dart';

/// PlateDay 设计令牌（源自 DESIGN.md 暖象牙手账规范）。
abstract final class PlateColors {
  static const Color canvas = Color(0xFFFAF9F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSunk = Color(0xFFF0EEE6);
  static const Color ink = Color(0xFF141413);
  static const Color secondary = Color(0xFF5E5D59);
  static const Color tertiary = Color(0xFF8A8880);
  static const Color hairline = Color(0xFFE6E3DA);
  static const Color clay = Color(0xFFD97757);
  static const Color cta = Color(0xFF141413);
  static const Color ctaInk = Color(0xFFFAF9F5);
}

/// 衬线说日常，无衬线做工具。
abstract final class PlateText {
  static const List<String> _serifFallback = [
    'Noto Serif SC',
    'Songti SC',
    'STSong',
    'serif',
  ];

  static const TextStyle display = TextStyle(
    fontFamily: 'Noto Serif SC',
    fontFamilyFallback: _serifFallback,
    fontSize: 32,
    height: 1.28,
    fontWeight: FontWeight.w400,
    color: PlateColors.ink,
  );

  static const TextStyle title = TextStyle(
    fontFamily: 'Noto Serif SC',
    fontFamilyFallback: _serifFallback,
    fontSize: 24,
    height: 1.32,
    fontWeight: FontWeight.w700,
    color: PlateColors.ink,
  );

  static const TextStyle voice = TextStyle(
    fontFamily: 'Noto Serif SC',
    fontFamilyFallback: _serifFallback,
    fontSize: 16,
    height: 1.6,
    fontWeight: FontWeight.w400,
    color: PlateColors.ink,
  );

  static const TextStyle figure = TextStyle(
    fontFamily: 'Noto Serif SC',
    fontFamilyFallback: _serifFallback,
    fontSize: 56,
    height: 1.05,
    letterSpacing: -1.5,
    fontWeight: FontWeight.w400,
    color: PlateColors.ink,
  );

  static const TextStyle rowTitle = TextStyle(
    fontSize: 16,
    height: 1.38,
    fontWeight: FontWeight.w600,
    color: PlateColors.ink,
  );

  static const TextStyle body = TextStyle(
    fontSize: 15,
    height: 1.48,
    fontWeight: FontWeight.w400,
    color: PlateColors.secondary,
  );

  static const TextStyle meta = TextStyle(
    fontSize: 13,
    height: 1.38,
    fontWeight: FontWeight.w400,
    color: PlateColors.tertiary,
  );
}

ThemeData buildPlateDayTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: PlateColors.canvas,
    colorScheme: const ColorScheme.light(
      primary: PlateColors.cta,
      onPrimary: PlateColors.ctaInk,
      secondary: PlateColors.clay,
      onSecondary: PlateColors.surface,
      surface: PlateColors.surface,
      onSurface: PlateColors.ink,
      outline: PlateColors.hairline,
    ),
    dividerColor: PlateColors.hairline,
    appBarTheme: const AppBarTheme(
      backgroundColor: PlateColors.canvas,
      foregroundColor: PlateColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: PlateColors.ink,
      contentTextStyle: const TextStyle(color: PlateColors.ctaInk),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
