import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kThemeModePrefsKey = 'amoraliv_theme_mode';

ThemeMode themeModeFromPrefs(String? raw) {
  return switch (raw) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}

String themeModeToPrefs(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
  };
}

/// Persisted appearance: system / light / dark.
final themeModeProvider =
    StateNotifierProvider<ThemeModeController, ThemeMode>((ref) {
  return ThemeModeController();
});

class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController({ThemeMode? initial}) : super(initial ?? ThemeMode.system) {
    if (initial == null) {
      _load();
    } else {
      _hydrated = true;
    }
  }

  /// Bumps whenever the user picks a mode so an in-flight load cannot overwrite it.
  int _epoch = 0;
  bool _hydrated = false;

  bool get hydrated => _hydrated;

  Future<void> _load() async {
    final epoch = _epoch;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (epoch != _epoch) return;
      state = themeModeFromPrefs(prefs.getString(kThemeModePrefsKey));
    } catch (_) {
      // Keep current state.
    } finally {
      if (epoch == _epoch) _hydrated = true;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    _epoch++;
    state = mode;
    _hydrated = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kThemeModePrefsKey, themeModeToPrefs(mode));
    } catch (_) {}
  }
}
