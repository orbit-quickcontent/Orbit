import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_animate/flutter_animate.dart';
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

    // Request Location, Camera, Notification
    final statuses = await [
      Permission.locationWhenInUse,
      Permission.camera,
      Permission.notification,
    ].request();

    // After granting foreground location, we technically need background location for partners
    // We request it sequentially as per permission_handler docs
    if (statuses[Permission.locationWhenInUse]?.isGranted ?? false) {
      await Permission.locationAlways.request();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_permissions', true);

    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.surface,
                  border: Border.all(color: palette.borderSubtle, width: 1.5),
                  boxShadow: palette.cardShadow,
                ),
                child: Icon(
                  Icons.shield_outlined,
                  size: 52,
                  color: palette.primary,
                ),
              )
              .animate()
              .scale(begin: const Offset(0.7, 0.7), duration: 300.ms, curve: Curves.easeOutCubic)
              .fadeIn(duration: 250.ms),

              const SizedBox(height: 36),

              Text(
                'Required Permissions',
                textAlign: TextAlign.center,
                style: OrbitTypography.headlineMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              )
              .animate(delay: 80.ms).fadeIn(duration: 250.ms).slideY(begin: 0.08, duration: 250.ms, curve: Curves.easeOutCubic),

              const SizedBox(height: 14),

              Text(
                'To receive nearby shoot requests and navigate to clients, please allow access to Location, Notifications, and Camera verification.',
                textAlign: TextAlign.center,
                style: OrbitTypography.bodyLarge.copyWith(
                  color: palette.textSecondary,
                ),
              )
              .animate(delay: 140.ms).fadeIn(duration: 250.ms).slideY(begin: 0.08, duration: 250.ms, curve: Curves.easeOutCubic),

              const Spacer(),

              OrbitPrimaryButton(
                label: 'Grant Permissions',
                isLoading: _isLoading,
                onPressed: _isLoading ? null : _requestPermissions,
              ).animate(delay: 180.ms).fadeIn(duration: 250.ms).slideY(begin: 0.08, duration: 250.ms, curve: Curves.easeOutCubic),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
