import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/router.dart';
import 'core/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught platform error: $error');
    return true;
  };

  final savedMode = await loadSavedPartnerThemeMode();
  final platformBrightness =
      PlatformDispatcher.instance.platformBrightness;
  SystemChrome.setSystemUIOverlayStyle(
    OrbitTheme.systemUiForMode(savedMode, platformBrightness),
  );

  try {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  } catch (_) {}

  try {
    await Firebase.initializeApp();
  } catch (_) {}

  runApp(
    ProviderScope(
      overrides: [
        partnerThemeModeProvider.overrideWith(
          (_) => PartnerThemeModeNotifier(
            initialMode: savedMode,
            autoLoad: false,
          ),
        ),
      ],
      child: const OrbitPartnerApp(),
    ),
  );
}

class OrbitPartnerApp extends ConsumerWidget {
  const OrbitPartnerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(partnerRouterProvider);
    final themeMode = ref.watch(partnerThemeModeProvider);
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final resolvedUi =
        OrbitTheme.systemUiForMode(themeMode, platformBrightness);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemChrome.setSystemUIOverlayStyle(resolvedUi);
    });

    return MaterialApp.router(
      title: 'ORBIT Partner',
      debugShowCheckedModeBanner: false,
      theme: OrbitTheme.lightTheme,
      darkTheme: OrbitTheme.darkTheme,
      themeMode: themeMode,
      themeAnimationDuration: Duration.zero,
      routerConfig: router,
      builder: (context, child) {
        final palette = OrbitPartnerPalette.of(context);
        ErrorWidget.builder = (FlutterErrorDetails details) {
          return Material(
            color: palette.background,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  'Something went wrong. Please restart the app.',
                  style: OrbitTypography.bodyMedium.copyWith(color: palette.textPrimary),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        };
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: resolvedUi,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
