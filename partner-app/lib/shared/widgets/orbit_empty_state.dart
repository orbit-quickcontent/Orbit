import 'package:flutter/material.dart';
import '../../core/theme/orbit_theme.dart';
import 'orbit_button.dart';

class OrbitEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final String? subtitle;
  final String? ctaLabel;
  final String? actionLabel;
  final VoidCallback? onCtaPressed;
  final VoidCallback? onAction;

  const OrbitEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.subtitle,
    this.ctaLabel,
    this.actionLabel,
    this.onCtaPressed,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.space32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: palette.primaryTint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: palette.primary),
            ),
            const SizedBox(height: OrbitSpacing.space20),
            Text(
              title,
              style: OrbitTypography.headingMedium.copyWith(color: palette.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: OrbitSpacing.space8),
            Text(
              description ?? subtitle ?? '',
              style: OrbitTypography.bodyMedium.copyWith(color: palette.textSecondary),
              textAlign: TextAlign.center,
            ),
            if ((ctaLabel ?? actionLabel) != null &&
                (onCtaPressed ?? onAction) != null) ...[
              const SizedBox(height: OrbitSpacing.space24),
              SizedBox(
                width: 220,
                child: OrbitPrimaryButton(
                  label: (ctaLabel ?? actionLabel)!,
                  onPressed: onCtaPressed ?? onAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class OrbitErrorState extends StatelessWidget {
  final String title;
  final String description;
  final VoidCallback onRetry;

  const OrbitErrorState({
    super.key,
    this.title = 'Something went wrong',
    this.description = 'We encountered an error loading this data. Please try again.',
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.space32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: palette.dangerSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.warning_amber_rounded, size: 34, color: palette.danger),
            ),
            const SizedBox(height: OrbitSpacing.space20),
            Text(
              title,
              style: OrbitTypography.headingMedium.copyWith(color: palette.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: OrbitSpacing.space8),
            Text(
              description,
              style: OrbitTypography.bodyMedium.copyWith(color: palette.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: OrbitSpacing.space24),
            SizedBox(
              width: 180,
              child: OrbitSecondaryButton(
                label: 'Try Again',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
