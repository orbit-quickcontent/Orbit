import 'package:flutter/material.dart';
import '../../core/theme/orbit_theme.dart';

/// Adaptive Status Pill for Partner App
class OrbitStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;

  const OrbitStatusPill({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.icon,
  });

  factory OrbitStatusPill.fromStatus(String status) {
    switch (status.toUpperCase()) {
      case 'ONLINE':
      case 'ACCEPTED':
      case 'COMPLETED':
      case 'VERIFIED':
      case 'ACTIVE':
        return OrbitStatusPill(
          label: status.replaceAll('_', ' '),
          color: OrbitColors.success,
          backgroundColor: OrbitColors.successContainer,
          icon: Icons.check_circle_outline_rounded,
        );
      case 'DISPATCHING':
      case 'PARTNER_OFFERED':
      case 'PARTNER_ASSIGNED':
      case 'EN_ROUTE':
      case 'SHOOTING':
      case 'UPLOADING':
      case 'UPCOMING':
        return OrbitStatusPill(
          label: status.replaceAll('_', ' '),
          color: OrbitColors.accessibleOrangeLight,
          backgroundColor: OrbitColors.orangeTint,
          icon: Icons.schedule_rounded,
        );
      case 'PENDING':
      case 'OFFLINE':
        return OrbitStatusPill(
          label: status.replaceAll('_', ' '),
          color: OrbitColors.warning,
          backgroundColor: OrbitColors.warningContainer,
          icon: Icons.access_time_rounded,
        );
      case 'CANCELLED':
      case 'CANCELED':
      case 'DECLINED':
      case 'REJECTED':
      default:
        return OrbitStatusPill(
          label: status.replaceAll('_', ' '),
          color: OrbitColors.danger,
          backgroundColor: OrbitColors.dangerContainer,
          icon: Icons.cancel_outlined,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? color.withValues(alpha: 0.12);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: OrbitSpacing.space12,
        vertical: OrbitSpacing.space4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: OrbitRadius.roundedFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: OrbitSpacing.space4),
          ],
          Text(
            label,
            style: OrbitTypography.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
