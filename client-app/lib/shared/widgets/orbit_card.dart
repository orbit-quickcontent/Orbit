import 'package:flutter/material.dart';
import '../../core/theme/orbit_theme.dart';

/// Standard Soft Surface Card (20px radius, adapts between Light White and Black Midnight Ink)
class OrbitCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Border? border;
  final double borderRadius;

  const OrbitCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(OrbitSpacing.space20),
    this.onTap,
    this.backgroundColor,
    this.border,
    this.borderRadius = OrbitRadius.r20,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    final radius = BorderRadius.circular(borderRadius);
    final effectiveBorder = border ??
        (palette.cardBorder != null
            ? Border.all(color: palette.cardBorder!, width: 1)
            : null);

    final decoration = BoxDecoration(
      color: backgroundColor ?? palette.surface,
      borderRadius: radius,
      border: effectiveBorder,
      boxShadow: border == null ? palette.cardShadow : null,
    );

    if (onTap != null) {
      return Container(
        decoration: decoration,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              OrbitMotion.lightTap();
              onTap!();
            },
            child: Padding(
              padding: padding,
              child: child,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: padding,
      decoration: decoration,
      child: child,
    );
  }
}

/// Soft Elevated Overlay Card
class OrbitGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double blur;
  final double borderRadius;
  final Border? border;

  const OrbitGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(OrbitSpacing.space20),
    this.onTap,
    this.blur = 12.0,
    this.borderRadius = OrbitRadius.r20,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return OrbitCard(
      padding: padding,
      onTap: onTap,
      borderRadius: borderRadius,
      border: border,
      child: child,
    );
  }
}

/// Metric Card
class OrbitMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color? iconColor;

  const OrbitMetricCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: OrbitTypography.captionSemiBold.copyWith(color: palette.textSecondary),
                ),
              ),
              Icon(icon, size: 20, color: iconColor ?? palette.textPrimary),
            ],
          ),
          const SizedBox(height: OrbitSpacing.space8),
          Text(
            value,
            style: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: OrbitSpacing.space4),
            Text(
              subtitle!,
              style: OrbitTypography.caption.copyWith(color: palette.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
