import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kOrbitThemeModeKey = 'orbit_theme_mode';

/// Loads the saved [ThemeMode] cleanly before `runApp` so startup never
/// flashes the opposite theme.
Future<ThemeMode> loadSavedOrbitThemeMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kOrbitThemeModeKey);
    if (saved == null) return ThemeMode.light;
    return ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.light,
    );
  } catch (_) {
    return ThemeMode.light;
  }
}

/// Persisted theme preference notifier supporting Light (Off-White),
/// Black (Dark), and System modes.
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier({ThemeMode initialMode = ThemeMode.light, bool autoLoad = true})
      : super(initialMode) {
    if (autoLoad) {
      _loadSavedTheme();
    }
  }

  Future<void> _loadSavedTheme() async {
    final parsed = await loadSavedOrbitThemeMode();
    if (mounted && parsed != state) {
      state = parsed;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kOrbitThemeModeKey, mode.name);
    } catch (_) {}
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
  (ref) => ThemeModeNotifier(),
);
