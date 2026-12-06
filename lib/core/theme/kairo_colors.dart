import 'package:flutter/material.dart';

/// Refined Black · White · Emerald Green FinTech color tokens.
///
/// Crisp daylight white-and-emerald surfaces paired with a deep obsidian-black
/// night mode for effortless readability and standalone desktop polish.
abstract final class KairoColors {
  // Primary Emerald Green Accents
  static const Color dimeMint = Color(0xFF009951);       // Signature FinTech Emerald
  static const Color dimeMintBright = Color(0xFF10B981); // Crisp Emerald (Dark mode)
  static const Color dimeMintDeep = Color(0xFF00733C);   // Deep Emerald
  static const Color dimeMintSoft = Color(0xFFE6F6EE);   // Soft Emerald tint
  static const Color dimeTeal = Color(0xFF0F766E);       // Deep Emerald-Teal

  // Day Mode (Light): Crisp White, Soft Alabaster & Obsidian Ink
  static const Color canvasLight = Color(0xFFF6F8F7);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceSoftLight = Color(0xFFEEF3F0);
  static const Color borderLight = Color(0xFFE1E8E4);
  static const Color inkPrimaryLight = Color(0xFF0D1411);
  static const Color inkMutedLight = Color(0xFF4B5852);
  static const Color inkSubtleLight = Color(0xFF7B8982);

  // Night Mode (Dark): Deep Obsidian Black, Charcoal Surface & White Ink
  static const Color canvasDark = Color(0xFF0A0E0C);
  static const Color surfaceDark = Color(0xFF121815);
  static const Color surfaceSoftDark = Color(0xFF1A221E);
  static const Color borderDark = Color(0xFF24302A);
  static const Color inkPrimaryDark = Color(0xFFF4F7F5);
  static const Color inkMutedDark = Color(0xFF9EB0A6);
  static const Color inkSubtleDark = Color(0xFF6E8077);

  // Semantic Action Zones (Emerald / Amber / Muted Coral)
  static const Color buyEmerald = Color(0xFF059669);
  static const Color buyEmeraldSoft = Color(0xFFE6F6EE);
  static const Color buyEmeraldSoftDark = Color(0xFF0D2B1F);

  static const Color holdAmber = Color(0xFFD97706);
  static const Color holdAmberSoft = Color(0xFFFEF3C7);
  static const Color holdAmberSoftDark = Color(0xFF2E220D);

  static const Color sellCoral = Color(0xFFDC4C3E);
  static const Color sellCoralSoft = Color(0xFFFDECEB);
  static const Color sellCoralSoftDark = Color(0xFF331614);

  // Balanced Category Tones (High contrast in both Day & Night modes)
  static const Color catUsStock = Color(0xFF2563EB);     // Crisp Cobalt Blue
  static const Color catUsEtf = Color(0xFF009951);       // Signature Emerald
  static const Color catThStock = Color(0xFF0F766E);     // Deep Teal
  static const Color catThDr = Color(0xFF7C3AED);        // Royal Violet
  static const Color catGold = Color(0xFFD97706);        // Burnished Gold
  static const Color catForex = Color(0xFF059669);       // Forest Emerald
  static const Color catCrypto = Color(0xFFEA580C);      // Warm Amber-Orange
}

/// Adaptive surface & ink helper responding to Light / Dark editorial themes.
class KairoPalette {
  const KairoPalette._(this.isDark);

  factory KairoPalette.of(BuildContext context) {
    return KairoPalette._(Theme.of(context).brightness == Brightness.dark);
  }

  final bool isDark;

  Color get canvas => isDark ? KairoColors.canvasDark : KairoColors.canvasLight;
  Color get surface =>
      isDark ? KairoColors.surfaceDark : KairoColors.surfaceLight;
  Color get surfaceSoft =>
      isDark ? KairoColors.surfaceSoftDark : KairoColors.surfaceSoftLight;
  Color get border => isDark ? KairoColors.borderDark : KairoColors.borderLight;
  Color get inkPrimary =>
      isDark ? KairoColors.inkPrimaryDark : KairoColors.inkPrimaryLight;
  Color get inkMuted =>
      isDark ? KairoColors.inkMutedDark : KairoColors.inkMutedLight;
  Color get inkSubtle =>
      isDark ? KairoColors.inkSubtleDark : KairoColors.inkSubtleLight;

  Color get mintAccent =>
      isDark ? KairoColors.dimeMintBright : KairoColors.dimeMint;
  Color get mintSoft =>
      isDark ? KairoColors.buyEmeraldSoftDark : KairoColors.dimeMintSoft;

  Color buyBg() =>
      isDark ? KairoColors.buyEmeraldSoftDark : KairoColors.buyEmeraldSoft;
  Color holdBg() =>
      isDark ? KairoColors.holdAmberSoftDark : KairoColors.holdAmberSoft;
  Color sellBg() =>
      isDark ? KairoColors.sellCoralSoftDark : KairoColors.sellCoralSoft;
}

/// Responsive layout tokens so desktop, laptop, tablet, and mobile screens
/// use proportional horizontal breathing room without excessive empty sidebars.
class KairoResponsive {
  KairoResponsive._();

  static double horizontalPadding(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < 640) return 16;
    if (w < 1024) return 24;
    if (w < 1440) return 32;
    if (w < 1920) return 40;
    return 48;
  }

  static double maxContentWidth(
    BuildContext context, {
    bool isDetail = false,
  }) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < 1024) return double.infinity;
    if (w < 1440) return isDetail ? 1280 : 1360;
    if (w < 1920) return isDetail ? 1480 : 1640;
    return isDetail ? 1600 : 1800;
  }

  static EdgeInsets pagePadding(
    BuildContext context, {
    double top = 28,
    double bottom = 56,
  }) {
    final h = horizontalPadding(context);
    return EdgeInsets.fromLTRB(h, top, h, bottom);
  }

  static int cardColumns(double availableWidth, {int maxColumns = 3}) {
    if (availableWidth >= 1460 && maxColumns >= 4) return 4;
    if (availableWidth >= 1040 && maxColumns >= 3) return 3;
    if (availableWidth >= 660) return 2;
    return 1;
  }

  static double cardWidth(
    double availableWidth, {
    double gap = 20,
    int maxColumns = 3,
  }) {
    final cols = cardColumns(availableWidth, maxColumns: maxColumns);
    return (availableWidth - gap * (cols - 1)) / cols;
  }
}
