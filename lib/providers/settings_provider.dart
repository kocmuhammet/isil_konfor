import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// main.dart içinde gerçek değerle override edilir.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider main.dart içinde override edilmeli'),
);

/// Tema modunu (açık / koyu / sistem) saklar.
/// Tüm ekranlar koyu moda uyarlanana kadar varsayılan: açık.
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier(this._prefs) : super(_load(_prefs));

  final SharedPreferences _prefs;
  static const _key = 'theme_mode';
  static const ThemeMode defaultMode = ThemeMode.light;

  static ThemeMode _load(SharedPreferences prefs) {
    final saved = prefs.getString(_key);
    if (saved == 'dark') return ThemeMode.dark;
    if (saved == 'system') return ThemeMode.system;
    if (saved == 'light') return ThemeMode.light;
    return defaultMode;
  }

  void setMode(ThemeMode mode) {
    state = mode;
    _prefs.setString(_key, mode.name);
  }

  /// Açık -> Koyu -> Sistem -> Açık
  void cycle() {
    switch (state) {
      case ThemeMode.light:
        setMode(ThemeMode.dark);
        break;
      case ThemeMode.dark:
        setMode(ThemeMode.system);
        break;
      case ThemeMode.system:
        setMode(ThemeMode.light);
        break;
    }
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
  (ref) => ThemeModeNotifier(ref.watch(sharedPreferencesProvider)),
);