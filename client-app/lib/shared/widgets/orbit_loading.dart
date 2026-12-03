import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/theme/orbit_theme.dart';

/// Soft Adaptive Shimmer Loading Skeleton
class OrbitLoadingSkeleton extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const OrbitLoadingSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = OrbitRadius.r20,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return Shimmer.fromColors(
      baseColor: palette.surfaceMuted,
      highlightColor: palette.isDark ? palette.surfaceHighlight : palette.surface,
      period: const Duration(milliseconds: 1200),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: palette.surfaceMuted,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

/// Loading Card Placeholder
class OrbitLoadingCard extends StatelessWidget {
  final double height;
  const OrbitLoadingCard({super.key, this.height = 120.0});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: OrbitSpacing.cardGap),
      child: OrbitLoadingSkeleton(
        width: double.infinity,
        height: height,
        borderRadius: OrbitRadius.r20,
      ),
    );
  }
}
