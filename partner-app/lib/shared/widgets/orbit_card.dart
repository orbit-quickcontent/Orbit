import 'package:flutter/material.dart';
import '../../core/theme/orbit_theme.dart';

/// Standard Clean Card for Partner App (Porcelain Light / Night Slate)
class OrbitCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Border? border;
  final BorderRadius? borderRadius;

  const OrbitCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(OrbitSpacing.space16),
    this.onTap,
    this.backgroundColor,
    this.border,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    final radius = borderRadius ?? const BorderRadius.all(Radius.circular(18));

    final innerContent = onTap != null
        ? InkWell(
            borderRadius: radius,
            onTap: () {
              OrbitMotion.lightTap();
              onTap!();
            },
            child: Padding(padding: padding, child: child),
          )
        : Padding(padding: padding, child: child);

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: palette.cardShadow,
      ),
      child: Material(
        color: backgroundColor ?? palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: border?.top ??
              (palette.isDark
                  ? BorderSide(color: palette.borderSubtle, width: 1)
                  : BorderSide.none),
        ),
        clipBehavior: Clip.antiAlias,
        child: innerContent,
      ),
    );
  }
}

/// Metric Card for Operational Dashboard & Earnings
class OrbitMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color? iconColor;
  final Color? valueColor;

  const OrbitMetricCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    this.iconColor,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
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
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OrbitTypography.labelSmall.copyWith(
                    color: palette.textSecondary,
                    fontSize: 10,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Icon(icon, size: 18, color: iconColor ?? palette.primary),
            ],
          ),
          const SizedBox(height: OrbitSpacing.space8),
          Text(
            value,
            style: OrbitTypography.metricValue.copyWith(
              color: valueColor ?? palette.textPrimary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: OrbitSpacing.space4),
            Text(
              subtitle!,
              style: OrbitTypography.bodySmall.copyWith(
                fontSize: 12,
                color: palette.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
