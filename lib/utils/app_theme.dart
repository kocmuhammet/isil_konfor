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
    background: Color(0xFFF3F6FA),
    card: Colors.white,
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF64748B),
    border: Color(0xFFE2E8F0),
    primary: Color(0xFF0D9488),
    primarySoft: Color(0xFFE6F7F5),
    navActive: Color(0xFF0F766E),
  );

  static const dark = AppPalette(
    background: Color(0xFF0B1118),
    card: Color(0xFF151E29),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFF94A3B8),
    border: Color(0xFF243040),
    primary: Color(0xFF2DD4BF),
    primarySoft: Color(0xFF132E32),
    navActive: Color(0xFF5EEAD4),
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

  /// Hissedilen sıcaklığa göre dinamik atmosferik gradyan renkleri döner.
  static LinearGradient thermalGradient(double feelsLikeC) {
    if (feelsLikeC < 14) {
      // Soğuk / Serin: Derin buz ve kutup mavisi
      return const LinearGradient(
        colors: [Color(0xFF1E3A8A), Color(0xFF0284C7), Color(0xFF38BDF8)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else if (feelsLikeC <= 25) {
      // İdeal / Ilık: Zümrüt ve okyanus turkuazı
      return const LinearGradient(
        colors: [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF10B981)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else {
      // Sıcak / Bunaltıcı: Gün batımı turuncusu ve kehribar
      return const LinearGradient(
        colors: [Color(0xFFC2410C), Color(0xFFEA580C), Color(0xFFF59E0B)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
  }

  /// Hissedilen sıcaklığa göre hero kartı gölge/vurgu rengi.
  static Color thermalShadowColor(double feelsLikeC) {
    if (feelsLikeC < 14) return const Color(0xFF0284C7);
    if (feelsLikeC <= 25) return const Color(0xFF0D9488);
    return const Color(0xFFEA580C);
  }

  static ThemeData _build(Brightness brightness, AppPalette p) {
    final base = ThemeData(brightness: brightness);
    final isDark = brightness == Brightness.dark;

    return base.copyWith(
      scaffoldBackgroundColor: p.background,
      primaryColor: p.primary,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0D9488),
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
          foregroundColor: isDark ? const Color(0xFF042F2E) : Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      extensions: [p],
    );
  }
}