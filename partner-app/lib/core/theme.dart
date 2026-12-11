import 'package:flutter/material.dart';
import 'theme/orbit_theme.dart';

export 'theme/orbit_theme.dart';

/// ORBIT Partner App — Unified Adaptive Design System Wrapper
class OrbitPartnerTheme {
  OrbitPartnerTheme._();

  static const Color background = OrbitColors.background;
  static const Color surface = OrbitColors.surface;
  static const Color surfaceLow = OrbitColors.offWhite;
  static const Color surfaceHigh = OrbitColors.surfaceElevated;
  static const Color surfaceBorder = OrbitColors.borderSubtle;
  static const Color surfaceVariant = OrbitColors.surfaceHighlight;

  static const Color primary = OrbitColors.primary;
  static const Color primaryDim = OrbitColors.primaryDark;
  static const Color primaryContainer = OrbitColors.orangeTint;
  static const Color onPrimary = OrbitColors.midnightInk;

  static const Color secondary = OrbitColors.orange;
  static const Color secondaryContainer = OrbitColors.creamMuted;
  static const Color onSecondary = OrbitColors.midnightInk;

  static const Color tertiary = OrbitColors.orange;
  static const Color tertiaryContainer = OrbitColors.orangeTint;

  static const Color onSurface = OrbitColors.textPrimary;
  static const Color textSecondary = OrbitColors.textSecondary;
  static const Color onSurfaceVariant = OrbitColors.textSecondary;
  static const Color onBackground = OrbitColors.textPrimary;
  static const Color textMuted = OrbitColors.textMuted;

  static const Color error = OrbitColors.danger;
  static const Color online = OrbitColors.success;
  static const Color offline = OrbitColors.textMuted;
  static const Color warning = OrbitColors.warning;

  static const Color outline = OrbitColors.borderMedium;
  static const Color outlineFaint = OrbitColors.borderSubtle;
  static const Color border = OrbitColors.borderSubtle;

  static const LinearGradient partnerGradient = OrbitColors.primaryGradient;
  static const LinearGradient purpleGradient = OrbitColors.primaryGradient;

  static TextTheme get textTheme => TextTheme(
        displayLarge: OrbitTypography.displayLarge,
        displayMedium: OrbitTypography.displayMedium,
        headlineLarge: OrbitTypography.headingLarge,
        headlineMedium: OrbitTypography.headingMedium,
        headlineSmall: OrbitTypography.titleLarge,
        titleLarge: OrbitTypography.titleLarge,
        titleMedium: OrbitTypography.titleMedium,
        titleSmall: OrbitTypography.titleSmall,
        bodyLarge: OrbitTypography.bodyLarge,
        bodyMedium: OrbitTypography.bodyMedium,
        bodySmall: OrbitTypography.bodySmall,
        labelLarge: OrbitTypography.labelLarge,
        labelMedium: OrbitTypography.labelMedium,
        labelSmall: OrbitTypography.labelSmall,
      );

  static ThemeData get theme => OrbitTheme.lightTheme;
  static ThemeData get lightTheme => OrbitTheme.lightTheme;
  static ThemeData get darkTheme => OrbitTheme.darkTheme;
}

/// Elevated porcelain/white card adapter reading the active palette
class OrbitGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Border? customBorder;

  const OrbitGlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 18,
    this.backgroundColor,
    this.customBorder,
  });

  @override
  Widget build(BuildContext context) {
    final p = OrbitPartnerPalette.of(context);
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor ?? p.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: customBorder ??
            (p.isDark ? Border.all(color: p.borderSubtle, width: 1) : null),
        boxShadow: p.cardShadow,
      ),
      child: child,
    );
  }
}

/// Headline accent text (solid contrast without gradient noise)
class OrbitGradientText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const OrbitGradientText(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) {
    final p = OrbitPartnerPalette.of(context);
    return Text(
      text,
      style: (style ?? OrbitTypography.headingLarge).copyWith(color: p.primary),
    );
  }
}

/// Status chip
class OrbitStatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;

  const OrbitStatusChip({
    super.key,
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: OrbitTypography.labelSmall.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

/// Calm status indicator dot
class OrbitLivePulseDot extends StatelessWidget {
  final bool isOnline;
  const OrbitLivePulseDot({super.key, required this.isOnline});

  @override
  Widget build(BuildContext context) {
    final p = OrbitPartnerPalette.of(context);
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isOnline ? p.success : p.textDisabled,
      ),
    );
  }
}
