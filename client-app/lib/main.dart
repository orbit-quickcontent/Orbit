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

  SystemChrome.setSystemUIOverlayStyle(OrbitTheme.lightSystemUi);

  // Lock to portrait
  try {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  } catch (_) {}

  // Initialize Firebase safely
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Firebase not configured — continue without FCM
  }

  runApp(const ProviderScope(child: OrbitClientApp()));
}

class OrbitClientApp extends ConsumerWidget {
  const OrbitClientApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'ORBIT',
      debugShowCheckedModeBanner: false,
      theme: OrbitTheme.lightTheme,
      darkTheme: OrbitTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        final palette = OrbitPalette.of(context);
        SystemChrome.setSystemUIOverlayStyle(OrbitTheme.systemUiFor(context));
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
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
