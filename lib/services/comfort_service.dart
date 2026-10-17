import 'package:flutter/material.dart';

import '../models/weather_model.dart';

/// Konfor analizinin sonucu.
class ComfortAdvice {
  final int score; // 0-100
  final String level; // Konforlu, Kabul Edilebilir...
  final String sensation; // Soğuk, Serin, Nötr, Sıcak...
  final String headline; // Kıyafet başlığı
  final String detail; // Kıyafet açıklaması
  final List<String> tips;
  final IconData icon;
  final Color color;

  const ComfortAdvice({
    required this.score,
    required this.level,
    required this.sensation,
    required this.headline,
    required this.detail,
    required this.tips,
    required this.icon,
    required this.color,
  });
}

/// Sade ve açıklanabilir ısıl konfor modeli.
///
/// 1. Etkin sıcaklık = hissedilen sıcaklık (nem ve rüzgarı zaten içerir)
///    + aktivite düzeltmesi (yüksek nabız = vücut ısı üretimi artar).
/// 2. Konfor skoru = 100 - 4 * |etkin sıcaklık - 22 °C|, ardından UV,
///    hava kalitesi ve yağış cezaları (ASHRAE 55 konfor bölgesi mantığı).
/// 3. Etkin sıcaklık aralığına göre kıyafet katmanı seçilir.
class ComfortService {
  ComfortService._();

  static const double _idealTemp = 22;

  static ComfortAdvice evaluate(WeatherModel w, {int heartRate = 72}) {
    var eff = w.feelsLike;
    if (heartRate >= 120) {
      eff += 5;
    } else if (heartRate >= 100) {
      eff += 3;
    }

    var raw = 100 - (eff - _idealTemp).abs() * 4;
    if (w.uvIndex >= 8) {
      raw -= 10;
    } else if (w.uvIndex >= 6) {
      raw -= 5;
    }
    final aqi = w.aqi ?? 0;
    if (aqi > 60) {
      raw -= 10;
    } else if (aqi > 40) {
      raw -= 5;
    }
    if (w.isRainy || w.isSnowy) raw -= 5;
    final score = raw.clamp(0, 100).round();

    String headline;
    String detail;
    if (eff < 0) {
      headline = 'Kalın Kışlık Kombin';
      detail = 'Termal içlik, kalın mont, bere, atkı ve eldiven giyin.';
    } else if (eff < 8) {
      headline = 'Kışlık Mont ve Kazak';
      detail = 'Mont, kalın kazak ve bere önerilir; katmanlı giyinmek ısıyı korur.';
    } else if (eff < 14) {
      headline = 'Mont veya Kalın Ceket';
      detail = 'Uzun kollu bir üstün üzerine mont ya da kalın ceket yeterli olur.';
    } else if (eff < 19) {
      headline = 'Hafif Ceket ve Uzun Kol';
      detail = 'Uzun kollu tişört veya ince kazak üzerine hafif ceket ya da hırka alın.';
    } else if (eff < 25) {
      headline = 'Rahat Günlük Kıyafet';
      detail = 'Tişört veya ince uzun kollu yeterli; akşam için yanınızda ince bir hırka olsun.';
    } else if (eff < 30) {
      headline = 'Hafif ve Pamuklu';
      detail = 'Terletmeyen pamuklu tişört ve ince kumaşlar tercih edin.';
    } else {
      headline = 'Çok Hafif ve Açık Renk';
      detail = 'Bol, açık renkli ve nefes alan kumaşlar giyin.';
    }

    String sensation;
    if (eff < 5) {
      sensation = 'Çok Soğuk';
    } else if (eff < 14) {
      sensation = 'Soğuk';
    } else if (eff < 19) {
      sensation = 'Serin';
    } else if (eff <= 25) {
      sensation = 'Nötr (İdeal)';
    } else if (eff <= 30) {
      sensation = 'Sıcak';
    } else {
      sensation = 'Çok Sıcak';
    }

    final tips = <String>[];
    if (heartRate >= 100) {
      tips.add('Nabzınız yüksek: vücut ısınacağı için bir kat daha ince giyinin.');
    }
    if (w.isRainy) tips.add('Şemsiye veya yağmurluk alın.');
    if (w.isSnowy) tips.add('Su geçirmez ayakkabı giyin.');
    if (w.uvIndex >= 6) tips.add('Güneş kremi, şapka ve gözlük kullanın.');
    if (w.windSpeed >= 8) tips.add('Rüzgarlık işinize yarar.');
    if (aqi > 60) tips.add('Hava kalitesi düşük: dışarıda uzun kalmayın.');
    if (eff >= 30) tips.add('Bol su için, öğle sıcağından kaçının.');

    late String level;
    late IconData icon;
    late Color color;
    if (score >= 80) {
      level = 'Konforlu';
      icon = Icons.check;
      color = const Color(0xFF2E7D32);
    } else if (score >= 60) {
      level = 'Kabul Edilebilir';
      icon = Icons.info_outline;
      color = const Color(0xFFEF6C00);
    } else if (score >= 40) {
      level = 'Rahatsız Edici';
      icon = Icons.priority_high;
      color = const Color(0xFFE64A19);
    } else {
      level = 'Zorlayıcı';
      icon = Icons.warning_amber_rounded;
      color = const Color(0xFFC62828);
    }

    return ComfortAdvice(
      score: score,
      level: level,
      sensation: sensation,
      headline: headline,
      detail: detail,
      tips: tips,
      icon: icon,
      color: color,
    );
  }
}