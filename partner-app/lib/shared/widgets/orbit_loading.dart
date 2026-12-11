import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/theme/orbit_theme.dart';

class OrbitLoadingSkeleton extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const OrbitLoadingSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = OrbitRadius.r12,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    return Shimmer.fromColors(
      baseColor: palette.surfaceElevated,
      highlightColor: palette.surfaceHighlight,
      period: const Duration(milliseconds: 1200),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: palette.surfaceElevated,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class OrbitLoadingCard extends StatelessWidget {
  final double height;
  const OrbitLoadingCard({super.key, this.height = 120.0});

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    return Shimmer.fromColors(
      baseColor: palette.surfaceElevated,
      highlightColor: palette.surfaceHighlight,
      child: Container(
        height: height,
        margin: const EdgeInsets.only(bottom: OrbitSpacing.space16),
        decoration: BoxDecoration(
          color: palette.surfaceElevated,
          borderRadius: OrbitRadius.rounded20,
        ),
      ),
    );
  }
}

typedef OrbitSkeletonCard = OrbitLoadingCard;
