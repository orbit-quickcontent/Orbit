import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kPartnerThemeModeKey = 'orbit_partner_theme_mode';

/// Loads persisted partner [ThemeMode] before `runApp` so startup never
/// flashes the opposite theme.
Future<ThemeMode> loadSavedPartnerThemeMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kPartnerThemeModeKey);
    if (saved == null) return ThemeMode.light;
    return ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.light,
    );
  } catch (_) {
    return ThemeMode.light;
  }
}

/// Persisted theme preference for ORBIT Partner App.
/// Defaults to Off-White Light mode matching Client App,
/// with Black Dark and System modes selectable from Creator Profile Settings.
class PartnerThemeModeNotifier extends StateNotifier<ThemeMode> {
  PartnerThemeModeNotifier({
    ThemeMode initialMode = ThemeMode.light,
    bool autoLoad = true,
  }) : super(initialMode) {
    if (autoLoad) {
      _loadSavedTheme();
    }
  }

  Future<void> _loadSavedTheme() async {
    final parsed = await loadSavedPartnerThemeMode();
    if (mounted && parsed != state) {
      state = parsed;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kPartnerThemeModeKey, mode.name);
    } catch (_) {}
  }
}

final partnerThemeModeProvider =
    StateNotifierProvider<PartnerThemeModeNotifier, ThemeMode>(
  (ref) => PartnerThemeModeNotifier(),
);
