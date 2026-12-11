import 'package:flutter/material.dart';
import 'orbit_colors.dart';

/// ORBIT Typography System for Partner App
/// Built on bundled Plus Jakarta Sans with tabular figures for financial
/// and navigation telemetry legibility.
class OrbitTypography {
  OrbitTypography._();

  static const String _fontFamily = 'PlusJakartaSans';
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  // Display / Amounts (28 - 34px)
  static TextStyle displayLarge = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    color: OrbitColors.textPrimary,
    height: 1.15,
    fontFeatures: _tabular,
  );

  static TextStyle displayMedium = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: OrbitColors.textPrimary,
    height: 1.2,
    fontFeatures: _tabular,
  );

  // Headings (20 - 24px)
  static TextStyle headingLarge = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: OrbitColors.textPrimary,
    height: 1.25,
  );

  static TextStyle headingMedium = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: OrbitColors.textPrimary,
    height: 1.3,
  );

  static TextStyle get displaySmall => headingLarge;
  static TextStyle get headlineLarge => headingLarge;
  static TextStyle get headlineMedium => headingMedium;
  static TextStyle get headlineSmall => titleLarge;

  // Titles (15 - 18px)
  static TextStyle titleLarge = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
    color: OrbitColors.textPrimary,
    height: 1.3,
  );

  static TextStyle titleMedium = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: OrbitColors.textPrimary,
    height: 1.35,
  );

  static TextStyle titleSmall = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: OrbitColors.textPrimary,
    height: 1.35,
  );

  // Body (13 - 15px)
  static TextStyle bodyLarge = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: OrbitColors.textSecondary,
    height: 1.45,
  );

  static TextStyle bodyMedium = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: OrbitColors.textSecondary,
    height: 1.45,
  );

  static TextStyle bodySmall = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: OrbitColors.textSecondary,
    height: 1.4,
  );

  // Captions & Micro-Labels (11 - 13px)
  static TextStyle labelLarge = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    color: OrbitColors.textPrimary,
    fontFeatures: _tabular,
  );

  static TextStyle labelMedium = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: OrbitColors.textSecondary,
    fontFeatures: _tabular,
  );

  static TextStyle labelSmall = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.7,
    color: OrbitColors.textSecondary,
    fontFeatures: _tabular,
  );

  static TextStyle get caption => labelMedium;

  static TextStyle tabularFigures(TextStyle style) =>
      style.copyWith(fontFeatures: _tabular);

  // Numeric Metrics
  static TextStyle metricValue = const TextStyle(
    fontFamily: _fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: OrbitColors.textPrimary,
    fontFeatures: _tabular,
  );
}
