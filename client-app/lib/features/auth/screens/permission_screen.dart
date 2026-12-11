import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _isLoading = false;

  Future<void> _requestPermissions() async {
    setState(() => _isLoading = true);

    await [
      Permission.locationWhenInUse,
      Permission.notification,
    ].request();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_permissions', true);

    if (!mounted) return;
    context.go('/onboarding');
  }

  void _skip() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_permissions', true);

    if (!mounted) return;
    context.go('/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(OrbitSpacing.sidePadding),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.surface,
                    border: palette.cardBorder != null
                        ? Border.all(color: palette.cardBorder!, width: 1)
                        : null,
                    boxShadow: palette.cardShadow,
                  ),
                  child: Icon(
                    LucideIcons.mapPin,
                    size: 42,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: OrbitSpacing.space32),
                Text(
                  'Allow location & updates',
                  textAlign: TextAlign.center,
                  style: OrbitTypography.headline.copyWith(color: palette.textPrimary),
                ),
                const SizedBox(height: OrbitSpacing.space12),
                Text(
                  'We use your location to match nearby creators and notifications to alert you when they arrive or your reel is ready.',
                  textAlign: TextAlign.center,
                  style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
                ),
                const Spacer(),
                OrbitPrimaryButton(
                  label: 'Allow access',
                  isLoading: _isLoading,
                  onPressed: _isLoading ? null : _requestPermissions,
                ),
                const SizedBox(height: OrbitSpacing.space12),
                OrbitSecondaryButton(
                  label: 'Maybe later',
                  height: OrbitSpacing.minTouchTarget,
                  onPressed: _skip,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
