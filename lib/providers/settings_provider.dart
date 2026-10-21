import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// main.dart içinde gerçek değerle override edilir.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider main.dart içinde override edilmeli'),
);

// ---------------------------------------------------------------
// Tema
// ---------------------------------------------------------------
/// Varsayılan: telefonun açık/koyu mod ayarını izle.
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier(this._prefs) : super(_load(_prefs));

  final SharedPreferences _prefs;
  static const _key = 'theme_mode';
  static const ThemeMode defaultMode = ThemeMode.system;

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

// ---------------------------------------------------------------
// Genel amaçlı kalıcı ayarlar
// ---------------------------------------------------------------
class BoolPrefNotifier extends StateNotifier<bool> {
  BoolPrefNotifier(SharedPreferences prefs, String key, bool defaultValue)
      : _prefs = prefs,
        _key = key,
        super(prefs.getBool(key) ?? defaultValue);

  final SharedPreferences _prefs;
  final String _key;

  void set(bool value) {
    state = value;
    _prefs.setBool(_key, value);
  }
}

class StringListPrefNotifier extends StateNotifier<List<String>> {
  StringListPrefNotifier(SharedPreferences prefs, String key, List<String> defaultValue)
      : _prefs = prefs,
        _key = key,
        super(prefs.getStringList(key) ?? defaultValue);

  final SharedPreferences _prefs;
  final String _key;

  void set(List<String> value) {
    state = value;
    _prefs.setStringList(_key, value);
  }
}

StateNotifierProvider<BoolPrefNotifier, bool> _boolPref(String key, bool def) =>
    StateNotifierProvider<BoolPrefNotifier, bool>(
      (ref) => BoolPrefNotifier(ref.watch(sharedPreferencesProvider), key, def),
    );

/// Kaydı olmayan geçmiş saatleri örnek (simülasyon) veriyle doldur.
final demoDataProvider = _boolPref('demo_data', true);

/// KVKK: sağlık/konfor geçmişinin saklanmasına açık rıza.
final consentProvider = _boolPref('consent_health', false);

/// Rıza sorusu kullanıcıya gösterildi mi?
final consentDecidedProvider = _boolPref('consent_decided', false);

// Bildirim tercihleri (bildirimler bir sonraki adımda gönderilmeye başlayacak)
final notifDailyProvider = _boolPref('notif_daily', true);
final notifExtremeProvider = _boolPref('notif_extreme', true);
final notifHealthProvider = _boolPref('notif_health', true);
final notifFeedbackProvider = _boolPref('notif_feedback', true);

/// Profil hedefleri (kimlikleri). Varsayılan: ilk üç hedef.
final goalsProvider = StateNotifierProvider<StringListPrefNotifier, List<String>>(
  (ref) => StringListPrefNotifier(
    ref.watch(sharedPreferencesProvider),
    'goals',
    const ['comfort', 'health', 'clothing'],
  ),
);
