import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/orbit_theme.dart';

/// Standard Modal Bottom Sheet Wrapper (Thumb-Zone Friendly)
class OrbitBottomSheet extends StatelessWidget {
  final Widget child;
  final String? title;
  final VoidCallback? onClose;

  const OrbitBottomSheet({
    super.key,
    required this.child,
    this.title,
    this.onClose,
  });

  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    String? title,
  }) {
    OrbitMotion.lightTap();
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => OrbitBottomSheet(title: title, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    final sheetBg = palette.isDark ? palette.surfaceElevated : palette.surface;
    const topRadius = BorderRadius.vertical(top: Radius.circular(OrbitRadius.r20));

    return Material(
      color: sheetBg,
      borderRadius: topRadius,
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: EdgeInsets.only(
          left: OrbitSpacing.space20,
          right: OrbitSpacing.space20,
          top: OrbitSpacing.space16,
          bottom: MediaQuery.of(context).viewInsets.bottom + OrbitSpacing.space24,
        ),
        decoration: BoxDecoration(
          borderRadius: topRadius,
          border: palette.isDark
              ? Border(top: BorderSide(color: palette.borderSubtle, width: 1))
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.borderMedium,
                  borderRadius: OrbitRadius.pill,
                ),
              ),
            ),
            if (title != null) ...[
              const SizedBox(height: OrbitSpacing.space20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      style: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
                    ),
                  ),
                  IconButton(
                    icon: Icon(LucideIcons.x, size: 20, color: palette.textSecondary),
                    onPressed: onClose ?? () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              Divider(color: palette.borderSubtle, height: OrbitSpacing.space24),
            ] else ...[
              const SizedBox(height: OrbitSpacing.space16),
            ],
            child,
          ],
        ),
      ),
    );
  }
}
