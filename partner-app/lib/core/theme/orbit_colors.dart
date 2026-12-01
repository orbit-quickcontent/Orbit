import 'package:flutter/material.dart';

/// ORBIT Partner App — Unified Brand Palette
/// Black bg (#000000), Midnight Ink (#04061B), Deep Blue (#023341),
/// Orbit Orange (#FF7100), and Off White (#FCF5E3).
class OrbitColors {
  OrbitColors._();

  // Core Brand Tokens
  static const Color midnightInk = Color(0xFF04061B);
  static const Color deepBlue = Color(0xFF023341);
  static const Color orbitOrange = Color(0xFFFF7100);
  static const Color offWhite = Color(0xFFFCF5E3);

  // Background & Surfaces
  static const Color background = Color(0xFF000000);
  static const Color surface = midnightInk;
  static const Color surfaceElevated = deepBlue;
  static const Color surfaceHighlight = Color(0xFF054557);
  static const Color surfaceContainerLowest = Color(0xFF02030D);

  // Brand Accent (Orbit Orange)
  static const Color primary = orbitOrange;
  static const Color primaryLight = Color(0xFFFF9238);
  static const Color primaryDark = Color(0xFFCC5A00);
  static const Color secondary = orbitOrange;
  static const Color secondaryDark = deepBlue;
  static const Color cyanAccent = Color(0xFFFF9238);

  // Semantic Colors (High functional meaning)
  static const Color success = Color(0xFF22C55E);       // Online, accepted, completed, payout
  static const Color successContainer = Color(0xFF052E16);
  static const Color warning = Color(0xFFF59E0B);       // Waiting, pending, countdown
  static const Color warningContainer = Color(0xFF451A03);
  static const Color danger = Color(0xFFEF4444);        // Cancelled, rejected, errors
  static const Color dangerContainer = Color(0xFF450A0A);
  static const Color info = Color(0xFFFF9238);          // Navigation, location, updates

  // Text & Content Hierarchy (Off White)
  static const Color textPrimary = offWhite;
  static const Color textSecondary = Color(0xFFC9C2B2);
  static const Color textMuted = Color(0xFF8C877B);
  static const Color textDisabled = Color(0xFF57544D);

  // Crisp Operational Borders
  static const Color borderSubtle = Color(0xFF0B2A38);
  static const Color borderMedium = deepBlue;
  static const Color borderStrong = Color(0xFF0E4B5E);
  static const Color borderPrimary = Color(0x66FF7100);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFFF7100), Color(0xFFFF9238)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF023341), Color(0xFF04061B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient glassGradient = LinearGradient(
    colors: [Color(0xCC04061B), Color(0x99023341)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
