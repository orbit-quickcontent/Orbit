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

  await Future.wait([
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]).catchError((_) {}),
    Firebase.initializeApp().then<void>((_) {}).catchError((_) {}),
  ]);

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return const Material(
      color: Color(0xFF000000),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text(
            'Something went wrong. Please restart the app.',
            style: TextStyle(color: Color(0xFFFCF5E3)),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  };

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
  static SystemUiOverlayStyle? _lastAppliedUi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final resolvedUi =
        OrbitTheme.systemUiForMode(themeMode, platformBrightness);

    if (_lastAppliedUi != resolvedUi) {
      _lastAppliedUi = resolvedUi;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        SystemChrome.setSystemUIOverlayStyle(resolvedUi);
      });
    }

    return MaterialApp.router(
      title: 'ORBIT',
      debugShowCheckedModeBanner: false,
      theme: OrbitTheme.lightTheme,
      darkTheme: OrbitTheme.darkTheme,
      themeMode: themeMode,
      themeAnimationDuration: Duration.zero,
      routerConfig: router,
      builder: (context, child) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: resolvedUi,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
