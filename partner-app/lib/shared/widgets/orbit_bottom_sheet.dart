import 'package:flutter/material.dart';
import '../../core/theme/orbit_theme.dart';

/// Standard Floating Rounded Bottom Sheet for Partner App
class OrbitBottomSheet extends StatelessWidget {
  final Widget child;
  final String? title;
  final String? subtitle;
  final VoidCallback? onClose;

  const OrbitBottomSheet({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.onClose,
  });

  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    String? title,
    String? subtitle,
  }) {
    OrbitMotion.lightTap();
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => OrbitBottomSheet(
        title: title,
        subtitle: subtitle,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    return Container(
      padding: EdgeInsets.only(
        left: OrbitSpacing.space24,
        right: OrbitSpacing.space24,
        top: OrbitSpacing.space12,
        bottom: MediaQuery.of(context).viewInsets.bottom + OrbitSpacing.space24,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: palette.sheetShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: palette.borderStrong,
                borderRadius: OrbitRadius.roundedFull,
              ),
            ),
          ),
          if (title != null) ...[
            const SizedBox(height: OrbitSpacing.space16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title!,
                        style: OrbitTypography.titleLarge
                            .copyWith(color: palette.textPrimary),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle!,
                          style: OrbitTypography.caption
                              .copyWith(color: palette.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    size: 22,
                    color: palette.textSecondary,
                  ),
                  onPressed: onClose ?? () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Divider(color: palette.divider, height: OrbitSpacing.space20),
          ] else ...[
            const SizedBox(height: OrbitSpacing.space16),
          ],
          child,
        ],
      ),
    );
  }
}
