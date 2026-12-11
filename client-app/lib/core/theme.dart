import 'package:flutter/material.dart';
import 'theme/orbit_theme.dart';
export 'theme/orbit_theme.dart';

/// Backward-compatible adapter delegating to the unified dual design system in `orbit_theme.dart`.
class OrbitClientTheme {
  OrbitClientTheme._();

  static const Color background = OrbitColors.background;
  static const Color surfaceContainerLowest = OrbitColors.surfaceContainerLowest;
  static const Color surfaceContainerLow = OrbitColors.surface;
  static const Color surface = OrbitColors.surface;
  static const Color surfaceHigh = OrbitColors.surfaceMuted;
  static const Color surfaceHighest = OrbitColors.surfaceHighlight;
  static const Color surfaceBright = OrbitColors.surfaceHighlight;

  static const Color primary = OrbitColors.accent;
  static const Color primaryContainer = OrbitColors.surfaceMuted;
  static const Color primaryFixed = OrbitColors.accent;
  static const Color onPrimary = OrbitColors.onAccent;
  static const Color onPrimaryContainer = OrbitColors.textPrimary;

  static const Color secondary = OrbitColors.accent;
  static const Color secondaryContainer = OrbitColors.surfaceMuted;
  static const Color onSecondary = OrbitColors.onAccent;
  static const Color onSecondaryContainer = OrbitColors.textPrimary;

  static const Color onSurface = OrbitColors.textPrimary;
  static const Color onSurfaceVariant = OrbitColors.textSecondary;
  static const Color onBackground = OrbitColors.textPrimary;
  static const Color outline = OrbitColors.borderMedium;
  static const Color outlineVariant = OrbitColors.borderSubtle;
  static const Color border = OrbitColors.borderSubtle;

  static const Color error = OrbitColors.danger;
  static const Color errorContainer = OrbitColors.dangerSurface;
  static const Color success = OrbitColors.success;

  static const Color spaceNavy = OrbitColors.navBar;
  static const Color brandCyan = OrbitColors.accent;
  static const Color brandPurple = OrbitColors.accent;

  @Deprecated('Use solid OrbitColors.accent instead of gradients')
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [OrbitColors.accent, OrbitColors.accent],
  );

  static TextTheme get textTheme => OrbitTheme.lightTheme.textTheme;
  static ThemeData get theme => OrbitTheme.lightTheme;
}

class OrbitGradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double height;
  final double? width;

  const OrbitGradientButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.height = OrbitSpacing.primaryCtaHeight,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return SizedBox(
      height: height,
      width: width ?? double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: palette.onAccent, strokeWidth: 2),
              )
            : Text(
                label,
                style: OrbitTypography.bodyBold.copyWith(color: palette.onAccent),
              ),
      ),
    );
  }
}

class OrbitGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;

  const OrbitGlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = OrbitRadius.r20,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return Container(
      padding: padding ?? const EdgeInsets.all(OrbitSpacing.space20),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: palette.cardBorder != null ? Border.all(color: palette.cardBorder!, width: 1) : null,
        boxShadow: palette.cardShadow,
      ),
      child: child,
    );
  }
}

class OrbitGradientText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const OrbitGradientText(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return Text(
      text,
      style: (style ?? OrbitTypography.headline).copyWith(color: palette.textPrimary),
    );
  }
}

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
      padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.space12, vertical: OrbitSpacing.space4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: OrbitRadius.pill,
      ),
      child: Text(
        label,
        style: OrbitTypography.captionSemiBold.copyWith(color: color),
      ),
    );
  }
}
