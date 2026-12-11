import 'package:flutter/material.dart';
import '../../core/theme/orbit_theme.dart';

/// Primary Dominant Action Button for Partner App (Solid Orbit Orange #FF7100, Midnight Ink #04061B text)
class OrbitPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final double height;
  final Color? backgroundColor;
  final Color? textColor;

  const OrbitPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.height = OrbitSpacing.primaryCtaHeight,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    final isEnabled = onPressed != null && !isLoading;
    final bg = backgroundColor ?? palette.primary;
    final fg = textColor ?? palette.onPrimary;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: label,
      child: Container(
        height: height,
        constraints: const BoxConstraints(
          minWidth: double.infinity,
          minHeight: OrbitSpacing.minTouchTarget,
        ),
        decoration: BoxDecoration(
          color: isEnabled ? bg : palette.surfaceHighlight,
          borderRadius: OrbitRadii.mediumBorder,
          boxShadow: isEnabled
              ? [
                  BoxShadow(
                    color: bg.withValues(alpha: 0.22),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: OrbitRadii.mediumBorder,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: OrbitRadii.mediumBorder,
            onTap: isEnabled
                ? () {
                    OrbitMotion.lightTap();
                    onPressed!();
                  }
                : null,
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(fg),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 19, color: isEnabled ? fg : palette.textMuted),
                          const SizedBox(width: OrbitSpacing.space8),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: OrbitTypography.titleSmall.copyWith(
                              color: isEnabled ? fg : palette.textMuted,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Accept Booking Button (Solid Orbit Orange #FF7100 with Midnight Ink text)
class OrbitAcceptButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final double height;

  const OrbitAcceptButton({
    super.key,
    this.label = 'Accept Shoot',
    required this.onPressed,
    this.isLoading = false,
    this.icon = Icons.check_circle_outline_rounded,
    this.height = OrbitSpacing.primaryCtaHeight,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    return OrbitPrimaryButton(
      label: label,
      onPressed: onPressed,
      isLoading: isLoading,
      icon: icon,
      height: height,
      backgroundColor: palette.primary,
      textColor: palette.onPrimary,
    );
  }
}

/// Secondary Elevated / Outlined Action Button for Partner App
class OrbitSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final Color? textColor;

  const OrbitSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = OrbitSpacing.primaryCtaHeight,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    final isEnabled = onPressed != null;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: label,
      child: Container(
        height: height,
        constraints: const BoxConstraints(
          minWidth: double.infinity,
          minHeight: OrbitSpacing.minTouchTarget,
        ),
        decoration: BoxDecoration(
          color: palette.surfaceElevated,
          borderRadius: OrbitRadii.mediumBorder,
          border: Border.all(color: palette.borderSubtle, width: 1),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: OrbitRadii.mediumBorder,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: OrbitRadii.mediumBorder,
            onTap: isEnabled
                ? () {
                    OrbitMotion.lightTap();
                    onPressed!();
                  }
                : null,
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 19, color: textColor ?? palette.textSecondary),
                    const SizedBox(width: OrbitSpacing.space8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OrbitTypography.titleSmall.copyWith(
                        color: textColor ?? palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Quiet Danger / Log Out Action Button
class OrbitDangerButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  const OrbitDangerButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = OrbitSpacing.primaryCtaHeight,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: Container(
        height: height,
        constraints: const BoxConstraints(
          minWidth: double.infinity,
          minHeight: OrbitSpacing.minTouchTarget,
        ),
        decoration: BoxDecoration(
          color: palette.dangerSurface,
          borderRadius: OrbitRadii.mediumBorder,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: OrbitRadii.mediumBorder,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: OrbitRadii.mediumBorder,
            onTap: onPressed != null
                ? () {
                    OrbitMotion.lightTap();
                    onPressed!();
                  }
                : null,
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 19, color: palette.danger),
                    const SizedBox(width: OrbitSpacing.space8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OrbitTypography.titleSmall.copyWith(
                        color: palette.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
