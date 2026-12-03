import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/orbit_theme.dart';
import 'orbit_button.dart';
import 'orbit_card.dart';

/// Zero-State Component
class OrbitEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? ctaLabel;
  final VoidCallback? onCtaPressed;

  const OrbitEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.ctaLabel,
    this.onCtaPressed,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.space24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 24, color: palette.textPrimary),
          ),
          const SizedBox(height: OrbitSpacing.space16),
          Text(
            title,
            style: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: OrbitSpacing.space8),
          Text(
            description,
            style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
            textAlign: TextAlign.center,
          ),
          if (ctaLabel != null && onCtaPressed != null) ...[
            const SizedBox(height: OrbitSpacing.space20),
            OrbitPrimaryButton(
              label: ctaLabel!,
              height: OrbitSpacing.minTouchTarget,
              onPressed: onCtaPressed,
            ),
          ],
        ],
      ),
    );
  }
}

/// Error State Component
class OrbitErrorState extends StatelessWidget {
  final String title;
  final String description;
  final VoidCallback onRetry;

  const OrbitErrorState({
    super.key,
    this.title = 'Couldn\'t load right now',
    this.description = 'Check your connection and try again.',
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.space24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: palette.dangerSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.circleAlert, size: 24, color: palette.danger),
          ),
          const SizedBox(height: OrbitSpacing.space16),
          Text(
            title,
            style: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: OrbitSpacing.space8),
          Text(
            description,
            style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: OrbitSpacing.space20),
          OrbitSecondaryButton(
            label: 'Try again',
            icon: LucideIcons.refreshCw,
            height: OrbitSpacing.minTouchTarget,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
