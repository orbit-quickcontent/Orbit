import 'package:flutter/material.dart';
import '../../core/theme/orbit_theme.dart';

/// Primary Pill Action Button (#FF7100 Orange fill, #04061B Midnight Ink label, flat)
class OrbitPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final double height;
  final Gradient? gradient;

  const OrbitPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.height = OrbitSpacing.primaryCtaHeight,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    final isEnabled = onPressed != null && !isLoading;
    final effectiveHeight = height < OrbitSpacing.minTouchTarget ? OrbitSpacing.minTouchTarget : height;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: label,
      child: SizedBox(
        width: double.infinity,
        height: effectiveHeight,
        child: Material(
          color: isEnabled ? palette.accent : palette.surfaceHighlight,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const StadiumBorder(),
            splashColor: palette.accentPressed.withValues(alpha: 0.35),
            highlightColor: palette.accentPressed.withValues(alpha: 0.25),
            onTap: isEnabled
                ? () {
                    OrbitMotion.lightTap();
                    onPressed!();
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.space20),
              child: Center(
                child: isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(palette.onAccent),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            Icon(
                              icon,
                              size: 18,
                              color: isEnabled ? palette.onAccent : palette.textDisabled,
                            ),
                            const SizedBox(width: OrbitSpacing.space8),
                          ],
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: OrbitTypography.bodyBold.copyWith(
                                color: isEnabled ? palette.onAccent : palette.textDisabled,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary Pill Action Button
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
    final palette = OrbitPalette.of(context);
    final isEnabled = onPressed != null;
    final effectiveHeight = height < OrbitSpacing.minTouchTarget ? OrbitSpacing.minTouchTarget : height;
    final fg = textColor ?? palette.textPrimary;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: label,
      child: SizedBox(
        width: double.infinity,
        height: effectiveHeight,
        child: Material(
          color: palette.surfaceMuted,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: isEnabled
                ? () {
                    OrbitMotion.lightTap();
                    onPressed!();
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.space20),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: fg),
                      const SizedBox(width: OrbitSpacing.space8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OrbitTypography.bodySemiBold.copyWith(color: fg),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
