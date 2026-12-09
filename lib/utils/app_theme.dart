import 'package:flutter/material.dart';

class AppPalette {
  final Color background;
  final Color card;
  final Color textPrimary;
  final Color textSecondary;
  final Color primary;
  final Color primarySoft;
  final Color border;

  Color get navActive => primary;

  const AppPalette({
    required this.background,
    required this.card,
    required this.textPrimary,
    required this.textSecondary,
    required this.primary,
    required this.primarySoft,
    required this.border,
  });
}

class AppTheme {
  static const AppPalette lightPalette = AppPalette(
    background: Color(0xFFF8F9FA),
    card: Colors.white,
    textPrimary: Color(0xFF212121),
    textSecondary: Color(0xFF757575),
    primary: Color(0xFF2E7D32),
    primarySoft: Color(0xFFE8F5E9),
    border: Color(0xFFE0E0E0),
  );

  static const AppPalette darkPalette = AppPalette(
    background: Color(0xFF121212),
    card: Color(0xFF1E1E1E),
    textPrimary: Color(0xFFF5F5F5),
    textSecondary: Color(0xFFB0B0B0),
    primary: Color(0xFF4CAF50),
    primarySoft: Color(0xFF1B3A24),
    border: Color(0xFF2C2C2C),
  );

  static ThemeData light({Color? seedColor}) {
    final primary = seedColor ?? lightPalette.primary;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: lightPalette.background,
      cardColor: lightPalette.card,
    );
  }

  static ThemeData dark({Color? seedColor}) {
    final primary = seedColor ?? darkPalette.primary;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: darkPalette.background,
      cardColor: darkPalette.card,
    );
  }

  static ThemeData get lightTheme => light();
  static ThemeData get darkTheme => dark();
}

extension AppThemeBuildContext on BuildContext {
  AppPalette get palette {
    final brightness = Theme.of(this).brightness;
    return brightness == Brightness.dark ? AppTheme.darkPalette : AppTheme.lightPalette;
  }
}