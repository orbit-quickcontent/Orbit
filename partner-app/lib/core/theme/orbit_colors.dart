import 'package:flutter/material.dart';

/// ORBIT Partner App — Unified Design System matching Client App
/// Brand Palette:
/// - Black: #000000 (Black dark theme background)
/// - Orange: #FF7100 (Primary buttons & active states; Midnight Ink text on orange)
/// - Midnight Ink: #04061B (Dark surface/cards & Light primary text/nav)
/// - Off-White: #FCF5E3 (Light theme background & Black dark primary text)
/// - Pure White: #FFFFFF (Elevated light cards & sheets)
class OrbitColors {
  OrbitColors._();

  static OrbitPartnerPalette of(BuildContext context) =>
      OrbitPartnerPalette.of(context);

  // Raw Brand Constants (identical to Client App)
  static const Color black = Color(0xFF000000);
  static const Color orange = Color(0xFFFF7100);
  static const Color orangePressed = Color(0xFFE06200);
  static const Color orangeTint = Color(0xFFFFEEDB);
  static const Color accessibleOrangeLight = Color(0xFFC85300);
  static const Color midnightInk = Color(0xFF04061B);
  static const Color offWhite = Color(0xFFFCF5E3);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color creamMuted = Color(0xFFF2EAD2);
  static const Color creamHighlight = Color(0xFFE7DEC2);

  // Backward-compatible semantic aliases
  static const Color porcelain = offWhite;
  static const Color slateTint = creamMuted;
  static const Color slateHighlight = creamHighlight;
  static const Color deepNight = black;
  static const Color nightSurface = midnightInk;
  static const Color nightElevated = Color(0xFF0C102E);

  // Light Default Static References (Off-White theme)
  static const Color background = offWhite;
  static const Color surface = pureWhite;
  static const Color surfaceElevated = creamMuted;
  static const Color surfaceHighlight = creamHighlight;
  static const Color surfaceContainerLowest = offWhite;

  // Primary Accent (#FF7100)
  static const Color primary = orange;
  static const Color primaryLight = Color(0xFFFF9238);
  static const Color primaryDark = orangePressed;
  static const Color onAccent = midnightInk;
  static const Color secondary = orange;
  static const Color secondaryDark = midnightInk;
  static const Color cyanAccent = orange;

  // Semantic Colors
  static const Color success = Color(0xFF15803D);
  static const Color successContainer = Color(0xFFE6F4EA);
  static const Color warning = Color(0xFFB45309);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color ratingGold = Color(0xFFFACC15);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerContainer = Color(0xFFFEE2E2);
  static const Color info = accessibleOrangeLight;

  // Text & Content Hierarchy
  static const Color textPrimary = midnightInk;
  static const Color textSecondary = Color(0xFF565563);
  static const Color textMuted = Color(0xFF747068);
  static const Color textDisabled = Color(0xFF9C9892);

  // Subtle Dividers & Borders
  static const Color borderSubtle = Color(0xFFE8DFC6);
  static const Color borderMedium = Color(0xFFD9CEB0);
  static const Color borderStrong = Color(0xFFC2B593);
  static const Color borderPrimary = Color(0x4DFF7100);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [orange, orange],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [offWhite, pureWhite],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient glassGradient = LinearGradient(
    colors: [pureWhite, creamMuted],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

@immutable
class OrbitPartnerPalette extends ThemeExtension<OrbitPartnerPalette> {
  final bool isDark;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceHighlight;
  final Color divider;
  final Color primary;
  final Color primaryPressed;
  final Color onPrimary;
  final Color primaryTint;
  final Color accentText;
  final Color brandOrange;
  final Color navBar;
  final Color navInactive;
  final Color ratingGold;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textDisabled;
  final Color success;
  final Color successSurface;
  final Color warning;
  final Color warningSurface;
  final Color danger;
  final Color dangerSurface;
  final Color borderSubtle;
  final Color borderStrong;
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> sheetShadow;

  const OrbitPartnerPalette({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceHighlight,
    required this.divider,
    required this.primary,
    required this.primaryPressed,
    required this.onPrimary,
    required this.primaryTint,
    required this.accentText,
    required this.brandOrange,
    required this.navBar,
    required this.navInactive,
    required this.ratingGold,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textDisabled,
    required this.success,
    required this.successSurface,
    required this.warning,
    required this.warningSurface,
    required this.danger,
    required this.dangerSurface,
    required this.borderSubtle,
    required this.borderStrong,
    required this.cardShadow,
    required this.sheetShadow,
  });

  /// Off-White Light Theme Palette (matching Client App)
  static const OrbitPartnerPalette light = OrbitPartnerPalette(
    isDark: false,
    background: Color(0xFFFCF5E3),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF2EAD2),
    surfaceHighlight: Color(0xFFE7DEC2),
    divider: Color(0xFFE8DFC6),
    primary: Color(0xFFFF7100),
    primaryPressed: Color(0xFFE06200),
    onPrimary: Color(0xFF04061B),
    primaryTint: Color(0xFFFFEEDB),
    accentText: Color(0xFFC85300),
    brandOrange: Color(0xFFFF7100),
    navBar: Color(0xFF04061B),
    navInactive: Color(0xFFC2BBAA),
    ratingGold: Color(0xFFFACC15),
    textPrimary: Color(0xFF04061B),
    textSecondary: Color(0xFF565563),
    textMuted: Color(0xFF747068),
    textDisabled: Color(0xFF9C9892),
    success: Color(0xFF15803D),
    successSurface: Color(0xFFE6F4EA),
    warning: Color(0xFFB45309),
    warningSurface: Color(0xFFFEF3C7),
    danger: Color(0xFFB91C1C),
    dangerSurface: Color(0xFFFEE2E2),
    borderSubtle: Color(0xFFE8DFC6),
    borderStrong: Color(0xFFC2B593),
    cardShadow: [
      BoxShadow(
        color: Color(0x0D04061B),
        blurRadius: 16,
        offset: Offset(0, 6),
      ),
    ],
    sheetShadow: [
      BoxShadow(
        color: Color(0x1604061B),
        blurRadius: 26,
        offset: Offset(0, -6),
      ),
    ],
  );

  /// Black & Midnight Ink Dark Theme Palette (matching Client App)
  static const OrbitPartnerPalette dark = OrbitPartnerPalette(
    isDark: true,
    background: Color(0xFF000000),
    surface: Color(0xFF04061B),
    surfaceElevated: Color(0xFF0C102E),
    surfaceHighlight: Color(0xFF19204A),
    divider: Color(0x1EFCF5E3),
    primary: Color(0xFFFF7100),
    primaryPressed: Color(0xFFE06200),
    onPrimary: Color(0xFF04061B),
    primaryTint: Color(0x28FF7100),
    accentText: Color(0xFFFF9238),
    brandOrange: Color(0xFFFF7100),
    navBar: Color(0xFF04061B),
    navInactive: Color(0xFFB3AC9C),
    ratingGold: Color(0xFFFACC15),
    textPrimary: Color(0xFFFCF5E3),
    textSecondary: Color(0xFFBFB8A7),
    textMuted: Color(0xFF9C9892),
    textDisabled: Color(0xFF6B6870),
    success: Color(0xFF4ADE80),
    successSurface: Color(0xFF0B2A1B),
    warning: Color(0xFFFBBF24),
    warningSurface: Color(0xFF2B2009),
    danger: Color(0xFFF87171),
    dangerSurface: Color(0xFF2E1216),
    borderSubtle: Color(0x1EFCF5E3),
    borderStrong: Color(0x4DFCF5E3),
    cardShadow: [
      BoxShadow(
        color: Color(0x40000000),
        blurRadius: 16,
        offset: Offset(0, 6),
      ),
    ],
    sheetShadow: [
      BoxShadow(
        color: Color(0x66000000),
        blurRadius: 24,
        offset: Offset(0, -6),
      ),
    ],
  );

  static OrbitPartnerPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<OrbitPartnerPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  OrbitPartnerPalette copyWith({bool? isDark}) => isDark == true ? dark : light;

  @override
  OrbitPartnerPalette lerp(ThemeExtension<OrbitPartnerPalette>? other, double t) {
    if (other is! OrbitPartnerPalette) return this;
    return t < 0.5 ? this : other;
  }
}
