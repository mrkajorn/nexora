import 'package:flutter/material.dart';

import 'kairo_colors.dart';

/// Tactile Indie Editorial ThemeData pairing Newsreader (Serif section headers)
/// with IBM Plex Sans Thai & JetBrains Mono for crisp tabular numbers.
abstract final class KairoTheme {
  static const List<String> _thaiBodySans = <String>[
    'IBM Plex Sans Thai',
    'Noto Sans Thai',
    'Thonburi',
    'sans-serif',
  ];

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final ink =
        isDark ? KairoColors.inkPrimaryDark : KairoColors.inkPrimaryLight;
    final muted = isDark ? KairoColors.inkMutedDark : KairoColors.inkMutedLight;
    final canvas = isDark ? KairoColors.canvasDark : KairoColors.canvasLight;
    final surface = isDark ? KairoColors.surfaceDark : KairoColors.surfaceLight;
    final border = isDark ? KairoColors.borderDark : KairoColors.borderLight;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'IBM Plex Sans Thai',
      fontFamilyFallback: _thaiBodySans,
      scaffoldBackgroundColor: canvas,
      dividerColor: border,
      colorScheme: ColorScheme.fromSeed(
        seedColor: KairoColors.dimeMint,
        primary: KairoColors.dimeMint,
        surface: surface,
        brightness: brightness,
      ),
      textTheme: TextTheme(
        displaySmall: TextStyle(
          fontFamily: 'IBM Plex Sans Thai',
          fontFamilyFallback: _thaiBodySans,
          fontSize: 28,
          height: 1.24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.45,
          color: ink,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'IBM Plex Sans Thai',
          fontFamilyFallback: _thaiBodySans,
          fontSize: 21,
          height: 1.30,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: ink,
        ),
        headlineSmall: TextStyle(
          fontFamily: 'IBM Plex Sans Thai',
          fontFamilyFallback: _thaiBodySans,
          fontSize: 17.5,
          height: 1.32,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: ink,
        ),
        titleMedium: TextStyle(
          fontFamily: 'IBM Plex Sans Thai',
          fontFamilyFallback: _thaiBodySans,
          fontSize: 15,
          height: 1.36,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
          color: ink,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'IBM Plex Sans Thai',
          fontFamilyFallback: _thaiBodySans,
          fontSize: 14,
          height: 1.58,
          fontWeight: FontWeight.w400,
          color: ink,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'IBM Plex Sans Thai',
          fontFamilyFallback: _thaiBodySans,
          fontSize: 13,
          height: 1.50,
          fontWeight: FontWeight.w400,
          color: muted,
        ),
        labelMedium: TextStyle(
          fontFamily: 'IBM Plex Sans Thai',
          fontFamilyFallback: _thaiBodySans,
          fontSize: 11.5,
          height: 1.28,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: muted,
        ),
      ),
    );
  }
}
