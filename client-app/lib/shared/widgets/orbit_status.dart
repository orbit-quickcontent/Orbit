import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/orbit_theme.dart';

/// Semantic Status Pill Component (soft tonal pill, adapts to Light & Black themes)
class OrbitStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;
  final String? _statusKey;

  const OrbitStatusPill({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.icon,
  }) : _statusKey = null;

  const OrbitStatusPill._fromStatusKey({
    required this.label,
    required this.color,
    required String statusKey,
    this.backgroundColor,
    this.icon,
  }) : _statusKey = statusKey;

  static String _formatStatusLabel(String status) {
    final cleaned = status.trim().replaceAll('_', ' ').toLowerCase();
    if (cleaned.isEmpty) return 'Pending';
    return '${cleaned[0].toUpperCase()}${cleaned.substring(1)}';
  }

  factory OrbitStatusPill.fromStatus(String status) {
    final key = status.toUpperCase();
    final formatted = _formatStatusLabel(status);
    switch (key) {
      case 'PAID':
      case 'ACCEPTED':
      case 'DELIVERED':
      case 'COMPLETED':
      case 'VERIFIED':
      case 'ACTIVE':
        return OrbitStatusPill._fromStatusKey(
          label: formatted,
          color: OrbitColors.success,
          backgroundColor: OrbitColors.successSurface,
          icon: LucideIcons.check,
          statusKey: 'SUCCESS',
        );
      case 'DISPATCHING':
      case 'PARTNER_OFFERED':
      case 'PARTNER_ASSIGNED':
      case 'EN_ROUTE':
      case 'SHOOTING':
      case 'UPLOADING':
      case 'EDITING':
        return OrbitStatusPill._fromStatusKey(
          label: formatted,
          color: OrbitColors.onAccent,
          backgroundColor: OrbitColors.accent,
          icon: LucideIcons.video,
          statusKey: 'ACCENT',
        );
      case 'PENDING':
      case 'PENDING_PAYMENT':
      case 'OFFLINE':
        return OrbitStatusPill._fromStatusKey(
          label: formatted,
          color: OrbitColors.warning,
          backgroundColor: OrbitColors.warningSurface,
          icon: LucideIcons.clock,
          statusKey: 'WARNING',
        );
      case 'CANCELLED':
      case 'FAILED':
      case 'REJECTED':
      default:
        return OrbitStatusPill._fromStatusKey(
          label: formatted,
          color: OrbitColors.danger,
          backgroundColor: OrbitColors.dangerSurface,
          icon: LucideIcons.circleAlert,
          statusKey: 'DANGER',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    Color effectiveFg = color;
    Color effectiveBg = backgroundColor ?? color.withValues(alpha: 0.12);

    switch (_statusKey) {
      case 'SUCCESS':
        effectiveFg = palette.success;
        effectiveBg = palette.successSurface;
        break;
      case 'ACCENT':
        effectiveFg = palette.onAccent;
        effectiveBg = palette.accent;
        break;
      case 'WARNING':
        effectiveFg = palette.warning;
        effectiveBg = palette.warningSurface;
        break;
      case 'DANGER':
        effectiveFg = palette.danger;
        effectiveBg = palette.dangerSurface;
        break;
      default:
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: OrbitSpacing.space12,
        vertical: OrbitSpacing.space4,
      ),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: OrbitRadius.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: effectiveFg),
            const SizedBox(width: OrbitSpacing.space4),
          ],
          Text(
            label,
            style: OrbitTypography.captionSemiBold.copyWith(color: effectiveFg),
          ),
        ],
      ),
    );
  }
}
