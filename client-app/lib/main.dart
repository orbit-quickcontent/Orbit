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

  final savedMode = await loadSavedOrbitThemeMode();
  final platformBrightness =
      PlatformDispatcher.instance.platformBrightness;
  final initialUi = OrbitTheme.systemUiForMode(savedMode, platformBrightness);
  SystemChrome.setSystemUIOverlayStyle(initialUi);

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
        themeModeProvider.overrideWith(
          (_) => ThemeModeNotifier(initialMode: savedMode, autoLoad: false),
        ),
      ],
      child: const OrbitClientApp(),
    ),
  );
}

class OrbitClientApp extends ConsumerWidget {
  const OrbitClientApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final resolvedUi =
        OrbitTheme.systemUiForMode(themeMode, platformBrightness);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemChrome.setSystemUIOverlayStyle(resolvedUi);
    });

    return MaterialApp.router(
      title: 'ORBIT',
      debugShowCheckedModeBanner: false,
      theme: OrbitTheme.lightTheme,
      darkTheme: OrbitTheme.darkTheme,
      themeMode: themeMode,
      themeAnimationDuration: Duration.zero,
      routerConfig: router,
      builder: (context, child) {
        final palette = OrbitPalette.of(context);
        ErrorWidget.builder = (FlutterErrorDetails details) {
          return Material(
            color: palette.background,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  'Something went wrong. Please restart the app.',
                  style: OrbitTypography.body.copyWith(color: palette.textPrimary),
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
