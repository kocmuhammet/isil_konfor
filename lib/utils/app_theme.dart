import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Açık ve koyu temada değişen renklerin tamamı burada.
/// Ekranlarda renk için: final p = context.palette; p.card, p.textPrimary ...
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color background;
  final Color card;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color primary;
  final Color primarySoft;
  final Color navActive;

  const AppPalette({
    required this.background,
    required this.card,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.primary,
    required this.primarySoft,
    required this.navActive,
  });

  static const light = AppPalette(
    background: Color(0xFFF8F9FA),
    card: Colors.white,
    textPrimary: Color(0xFF212121),
    textSecondary: Color(0xFF757575),
    border: Color(0xFFE8EAEC),
    primary: Color(0xFF2E7D32),
    primarySoft: Color(0xFFE8F5E9),
    navActive: Color(0xFF800020),
  );

  static const dark = AppPalette(
    background: Color(0xFF111513),
    card: Color(0xFF1B211E),
    textPrimary: Color(0xFFECEFF1),
    textSecondary: Color(0xFFA3ADA8),
    border: Color(0xFF2C3531),
    primary: Color(0xFF66BB6A),
    primarySoft: Color(0xFF1F3A26),
    navActive: Color(0xFFFF8A9B),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? card,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? primary,
    Color? primarySoft,
    Color? navActive,
  }) {
    return AppPalette(
      background: background ?? this.background,
      card: card ?? this.card,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      primary: primary ?? this.primary,
      primarySoft: primarySoft ?? this.primarySoft,
      navActive: navActive ?? this.navActive,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      navActive: Color.lerp(navActive, other.navActive, t)!,
    );
  }
}

extension PaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light, AppPalette.light);
  static ThemeData dark() => _build(Brightness.dark, AppPalette.dark);

  static ThemeData get lightTheme => light();
  static ThemeData get darkTheme => dark();

  static ThemeData _build(Brightness brightness, AppPalette p) {
    final base = ThemeData(brightness: brightness);
    final isDark = brightness == Brightness.dark;

    return base.copyWith(
      scaffoldBackgroundColor: p.background,
      primaryColor: p.primary,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2E7D32),
        brightness: brightness,
      ).copyWith(primary: p.primary, surface: p.card),
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme).apply(
        bodyColor: p.textPrimary,
        displayColor: p.textPrimary,
      ),
      dividerColor: p.border,
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: isDark ? Colors.black87 : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      extensions: [p],
    );
  }
}
