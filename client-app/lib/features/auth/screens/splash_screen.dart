import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    apiClient.warmUp();
    _navigate();
  }

  Future<void> _navigate() async {
    final results = await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 120)),
      SharedPreferences.getInstance(),
    ]);
    final prefs = results[1] as SharedPreferences;
    final hasSeenPermissions = prefs.getBool('has_seen_permissions') ?? false;

    if (!mounted) return;

    if (!hasSeenPermissions) {
      context.go('/permissions');
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.accent,
                ),
                child: Icon(
                  LucideIcons.video,
                  size: 40,
                  color: palette.onAccent,
                ),
              )
                  .animate()
                  .scaleXY(begin: 0.85, end: 1.0, duration: 300.ms, curve: Curves.easeOutCubic)
                  .fadeIn(duration: 250.ms),
              const SizedBox(height: OrbitSpacing.space24),
              Text(
                'Orbit',
                style: OrbitTypography.headline.copyWith(color: palette.textPrimary),
              ).animate(delay: 80.ms).fadeIn(duration: 280.ms),
              const SizedBox(height: OrbitSpacing.space8),
              Text(
                'Creators ready to shoot nearby',
                style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
              ).animate(delay: 140.ms).fadeIn(duration: 280.ms),
            ],
          ),
        ),
      ),
    );
  }
}
