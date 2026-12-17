import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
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
    partnerApiClient.warmUp();
    _navigate();
  }

  Future<void> _navigate() async {
    final results = await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 120)),
      SharedPreferences.getInstance(),
    ]);
    final prefs = results[1] as SharedPreferences;
    final hasSeenLanding = prefs.getBool('has_seen_landing') ?? false;
    final hasSeenPermissions = prefs.getBool('has_seen_permissions') ?? false;

    if (!mounted) return;

    if (!hasSeenLanding) {
      context.go('/landing');
    } else if (!hasSeenPermissions) {
      context.go('/permissions');
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    return Scaffold(
      backgroundColor: palette.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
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
                Icons.videocam_rounded,
                size: 52,
                color: palette.primary,
              ),
            )
                .animate()
                .scaleXY(
                    begin: 0.6,
                    end: 1.0,
                    duration: 350.ms,
                    curve: Curves.easeOutCubic)
                .fadeIn(duration: 250.ms),
            const SizedBox(height: 24),
            Text(
              'ORBIT Partner',
              style: OrbitTypography.headlineMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ).animate(delay: 100.ms).fadeIn(duration: 300.ms).slideY(
                begin: 0.1, duration: 300.ms, curve: Curves.easeOutCubic),
          ],
        ),
      ),
    );
  }
}
