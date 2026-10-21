import 'package:flutter/material.dart';

import '../models/weather_model.dart';

enum RiskLevel { low, medium, high }

/// Önerilen kıyafet / aksesuar. [asset] varsa resim, yoksa [emoji] gösterilir.
class OutfitItem {
  final String label;
  final String? asset;
  final String? emoji;
  const OutfitItem(this.label, {this.asset, this.emoji});
}

/// Konfor analizinin sonucu.
class ComfortAdvice {
  final int score; // 0-100
  final String level;
  final String sensation;
  final String summary;
  final String headline;
  final String detail;
  final List<String> tips;
  final List<OutfitItem> outfit;
  final String reason;
  final RiskLevel risk;
  final String riskMessage;
  final double effTemp; // kişisel kaydırma uygulanmamış etkin sıcaklık
  final double personalOffset;
  final IconData icon;
  final Color color;

  const ComfortAdvice({
    required this.score,
    required this.level,
    required this.sensation,
    required this.summary,
    required this.headline,
    required this.detail,
    required this.tips,
    required this.outfit,
    required this.reason,
    required this.risk,
    required this.riskMessage,
    required this.effTemp,
    required this.personalOffset,
    required this.icon,
    required this.color,
  });

  String get riskLabel {
    switch (risk) {
      case RiskLevel.low:
        return 'Düşük';
      case RiskLevel.medium:
        return 'Orta';
      case RiskLevel.high:
        return 'Yüksek';
    }
  }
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
  static const String _mont = 'assets/images/mont.png';
  static const String _tisort = 'assets/images/tisort.png';
  static const String _pantolon = 'assets/images/pantolon.png';
  static const String _ayakkabi = 'assets/images/ayakkabi.png';

  /// [personalOffset]: geri bildirimlerden öğrenilen kişisel ısıl eşik kaydırması (°C).
  /// Negatif = soğuğa dayanıklı (daha hafif giyim), pozitif = üşümeye yatkın.
  static ComfortAdvice evaluate(
    WeatherModel w, {
    int heartRate = 72,
    double personalOffset = 0,
  }) {
    var eff = w.feelsLike;
    if (heartRate >= 120) {
      eff += 5;
    } else if (heartRate >= 100) {
      eff += 3;
    }
    final rawEff = eff;
    eff = eff - personalOffset;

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

    // --- Kıyafet katmanı ---
    String headline;
    String detail;
    final outfit = <OutfitItem>[];
    if (eff < 0) {
      headline = 'Kalın Kışlık Kombin';
      detail = 'Termal içlik, kalın mont, bere, atkı ve eldiven giyin.';
      outfit.addAll(const [
        OutfitItem('Kalın Mont', asset: _mont),
        OutfitItem('Termal + Kazak', asset: _tisort),
        OutfitItem('Uzun Pantolon', asset: _pantolon),
        OutfitItem('Kapalı Ayakkabı', asset: _ayakkabi),
        OutfitItem('Atkı', emoji: '🧣'),
        OutfitItem('Eldiven', emoji: '🧤'),
      ]);
    } else if (eff < 8) {
      headline = 'Kışlık Mont ve Kazak';
      detail = 'Mont, kalın kazak ve bere önerilir; katmanlı giyinmek ısıyı korur.';
      outfit.addAll(const [
        OutfitItem('Kışlık Mont', asset: _mont),
        OutfitItem('Kalın Kazak', asset: _tisort),
        OutfitItem('Uzun Pantolon', asset: _pantolon),
        OutfitItem('Kapalı Ayakkabı', asset: _ayakkabi),
        OutfitItem('Atkı', emoji: '🧣'),
      ]);
    } else if (eff < 14) {
      headline = 'Mont veya Kalın Ceket';
      detail = 'Uzun kollu bir üstün üzerine mont ya da kalın ceket yeterli olur.';
      outfit.addAll(const [
        OutfitItem('Mont', asset: _mont),
        OutfitItem('Uzun Kollu', asset: _tisort),
        OutfitItem('Uzun Pantolon', asset: _pantolon),
        OutfitItem('Kapalı Ayakkabı', asset: _ayakkabi),
      ]);
    } else if (eff < 19) {
      headline = 'Hafif Ceket ve Uzun Kol';
      detail = 'Uzun kollu tişört veya ince kazak üzerine hafif ceket ya da hırka alın.';
      outfit.addAll(const [
        OutfitItem('İnce Mont', asset: _mont),
        OutfitItem('Uzun Kollu Tişört', asset: _tisort),
        OutfitItem('Uzun Pantolon', asset: _pantolon),
        OutfitItem('Spor Ayakkabı', asset: _ayakkabi),
      ]);
    } else if (eff < 25) {
      headline = 'Rahat Günlük Kıyafet';
      detail = 'Tişört veya ince uzun kollu yeterli; akşam için yanınızda ince bir hırka olsun.';
      outfit.addAll(const [
        OutfitItem('Tişört', asset: _tisort),
        OutfitItem('Pantolon', asset: _pantolon),
        OutfitItem('Spor Ayakkabı', asset: _ayakkabi),
      ]);
    } else if (eff < 30) {
      headline = 'Hafif ve Pamuklu';
      detail = 'Terletmeyen pamuklu tişört ve ince kumaşlar tercih edin.';
      outfit.addAll(const [
        OutfitItem('Pamuklu Tişört', asset: _tisort),
        OutfitItem('İnce Pantolon / Şort', asset: _pantolon),
        OutfitItem('Hafif Ayakkabı', asset: _ayakkabi),
      ]);
    } else {
      headline = 'Çok Hafif ve Açık Renk';
      detail = 'Bol, açık renkli ve nefes alan kumaşlar giyin.';
      outfit.addAll(const [
        OutfitItem('Açık Renk Tişört', asset: _tisort),
        OutfitItem('Şort / Keten', asset: _pantolon),
        OutfitItem('Hafif Ayakkabı', asset: _ayakkabi),
      ]);
    }
    if (w.isRainy) outfit.add(const OutfitItem('Şemsiye', emoji: '☂️'));
    if (w.uvIndex >= 6) {
      outfit.add(const OutfitItem('Güneş Gözlüğü', emoji: '🕶️'));
      outfit.add(const OutfitItem('Güneş Kremi', emoji: '🧴'));
    }

    // --- Isıl his ---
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

    // --- İpuçları ---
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

    // --- Risk ---
    final reasons = <String>[];
    if (eff <= 8) reasons.add('Soğuk nedeniyle üşüme riski var; kat kat giyinin.');
    if (eff >= 30) {
      reasons.add('Sıcak nedeniyle bitkinlik ve susuzluk riski var; bol su için, gölgede kalın.');
    }
    if (w.uvIndex >= 6) reasons.add('UV ışınları yüksek; güneşten korunun.');
    if (aqi > 60) reasons.add('Hava kalitesi düşük; açık havada uzun kalmayın.');
    if (w.windSpeed >= 14) reasons.add('Rüzgar çok kuvvetli; rüzgar kesici giyin.');

    RiskLevel risk = RiskLevel.low;
    if (eff <= -5 || eff >= 35 || w.uvIndex >= 8 || aqi > 80) {
      risk = RiskLevel.high;
    } else if (reasons.isNotEmpty) {
      risk = RiskLevel.medium;
    }
    final riskMessage =
        reasons.isEmpty ? 'Şu an için belirgin bir sağlık riski bulunmuyor.' : reasons.first;

    // --- Seviye / renk ---
    late String level;
    late String summary;
    late IconData icon;
    late Color color;
    if (score >= 80) {
      level = 'Konforlu';
      summary = 'Mevcut koşullar sizin için konforlu. Önerilen giyime devam edebilirsiniz.';
      icon = Icons.sentiment_very_satisfied;
      color = const Color(0xFF2E7D32);
    } else if (score >= 60) {
      level = 'Kabul Edilebilir';
      summary = 'Koşullar genel olarak kabul edilebilir; küçük ayarlamalar konforunuzu artırır.';
      icon = Icons.sentiment_satisfied;
      color = const Color(0xFFEF6C00);
    } else if (score >= 40) {
      level = 'Rahatsız Edici';
      summary = 'Koşullar rahatsız edici olabilir. Önerilen giyime dikkat edin.';
      icon = Icons.sentiment_neutral;
      color = const Color(0xFFE64A19);
    } else {
      level = 'Zorlayıcı';
      summary = 'Koşullar zorlayıcı. Uygun giyinin ve dışarıda kalma süresini azaltın.';
      icon = Icons.sentiment_dissatisfied;
      color = const Color(0xFFC62828);
    }

    final reason =
        'Hissedilen sıcaklık ${w.feelsLike.round()}°C, nem %${w.humidity}, rüzgar ${(w.windSpeed * 3.6).round()} km/sa. '
        '${heartRate >= 100 ? 'Nabzınız $heartRate bpm olduğu için vücut ısı üretiminiz yüksek kabul edildi. ' : 'Nabzınız $heartRate bpm ile dinlenme düzeyinde. '}'
        'Etkin sıcaklık ${eff.round()}°C; konfor aralığı (≈22°C) ile farkına göre katmanlar seçildi.';

    final personalNote = personalOffset.abs() >= 0.5
        ? ' Geri bildirimlerinizden öğrenilen kişisel eşiğiniz (${(22 + personalOffset).toStringAsFixed(1)}°C) kullanıldı.'
        : '';

    return ComfortAdvice(
      score: score,
      level: level,
      sensation: sensation,
      summary: summary,
      headline: headline,
      detail: detail,
      tips: tips,
      outfit: outfit,
      reason: reason + personalNote,
      risk: risk,
      riskMessage: riskMessage,
      effTemp: rawEff,
      personalOffset: personalOffset,
      icon: icon,
      color: color,
    );
  }
}
