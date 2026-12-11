import 'package:flutter/material.dart';
import '../../core/theme/orbit_theme.dart';

/// Crisp Origin-to-Destination vertical dotted connector component
/// modeled directly on the spatial timeline pattern in the Partner UI system.
class OrbitRouteTimeline extends StatelessWidget {
  final String originLabel;
  final String? originTime;
  final String destinationLabel;
  final String? destinationTime;

  const OrbitRouteTimeline({
    super.key,
    required this.originLabel,
    this.originTime,
    required this.destinationLabel,
    this.destinationTime,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Column(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: palette.primary,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Icon(
                  Icons.star_rounded,
                  size: 11,
                  color: palette.onPrimary,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Column(
                  children: List.generate(
                    3,
                    (_) => Container(
                      width: 2,
                      height: 3.5,
                      margin: const EdgeInsets.symmetric(vertical: 1.5),
                      decoration: BoxDecoration(
                        color: palette.borderStrong,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: palette.textPrimary,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Icon(
                  Icons.videocam_rounded,
                  size: 11,
                  color: palette.surface,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      originLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OrbitTypography.bodyMedium.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (originTime != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      originTime!,
                      style: OrbitTypography.labelMedium.copyWith(
                        color: palette.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      destinationLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OrbitTypography.bodyMedium.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (destinationTime != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      destinationTime!,
                      style: OrbitTypography.labelMedium.copyWith(
                        color: palette.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
