import 'package:flutter/material.dart';

import '../models/weather_model.dart';

enum RiskLevel { low, medium, high }

/// Önerilen kıyafet / aksesuar. [asset] varsa resim, yoksa [emoji] gösterilir.
class OutfitItem {
  final String category;
  final String name;
  final String label;
  final String? asset;
  final String? emoji;
  final double clo;

  const OutfitItem(
    this.label, {
    this.category = '',
    String? name,
    this.asset,
    this.emoji,
    this.clo = 0.0,
  }) : name = name ?? label;
}

/// Konfor analizinin sonucu (ASHRAE 55 + kişisel eşik + Online Ridge SGD ML).
class ComfortAdvice {
  final int score; // 0-100
  final double pmv; // -3.0 .. +3.0
  final String level;
  final String sensation;
  final String summary;
  final String headline;
  final String detail;
  final List<String> tips;
  final List<OutfitItem> outfit;
  final List<OutfitItem> outfits;
  final String reason;
  final RiskLevel risk;
  final RiskLevel riskLevel;
  final String riskLabel;
  final String riskMessage;
  final double effTemp; // kişisel kaydırma uygulanmamış etkin sıcaklık
  final double personalOffset; // °C
  final double mlAdjustment; // PMV
  final IconData icon;
  final Color color;

  const ComfortAdvice({
    required this.score,
    required this.pmv,
    required this.level,
    required this.sensation,
    required this.summary,
    required this.headline,
    required this.detail,
    required this.tips,
    required this.outfit,
    required this.reason,
    required this.risk,
    required this.riskLabel,
    required this.riskMessage,
    required this.effTemp,
    required this.personalOffset,
    required this.mlAdjustment,
    required this.icon,
    required this.color,
  })  : outfits = outfit,
        riskLevel = risk;
}

/// Hibrit ısıl konfor modeli:
///
/// 1. Etkin sıcaklık = hissedilen sıcaklık (nem ve rüzgarı içerir)
///    + aktivite/nabız düzeltmesi.
/// 2. Fiziksel PMV = (etkin sıcaklık - kişisel eşik - 21.5) / 4.2 + ML düzeltmesi.
/// 3. Konfor skoru = ASHRAE 55 bölgesi mesafesi + UV, hava kalitesi ve yağış cezaları.
/// 4. Düzeltilmiş etkin sıcaklığa göre 7 katmanlı kıyafet ve aksesuar seçimi.
class ComfortService {
  ComfortService._();

  static const double _idealTemp = 22.0;

  static const String _mont = 'assets/images/outfit/mont.png';
  static const String _ceket = 'assets/images/outfit/ceket.png';
  static const String _kazak = 'assets/images/outfit/kazak.png';
  static const String _tisort = 'assets/images/outfit/tisort.png';
  static const String _pantolon = 'assets/images/outfit/pantolon.png';
  static const String _sort = 'assets/images/outfit/sort.png';
  static const String _bot = 'assets/images/outfit/bot.png';
  static const String _sporAyakkabi = 'assets/images/outfit/spor_ayakkabi.png';
  static const String _atki = 'assets/images/outfit/atki.png';
  static const String _eldiven = 'assets/images/outfit/eldiven.png';
  static const String _semsiye = 'assets/images/outfit/semsiye.png';
  static const String _gozluk = 'assets/images/outfit/gozluk.png';
  static const String _gunesKremi = 'assets/images/outfit/gunes_kremi.png';

  /// [personalOffset]: geri bildirimlerden öğrenilen kişisel ısıl eşik kaydırması (°C).
  /// [mlAdjustment]: Online Ridge SGD modelinin PMV düzeltmesi (-0.8 .. +0.8).
  static ComfortAdvice evaluate(
    WeatherModel w, {
    int heartRate = 72,
    double personalOffset = 0.0,
    double mlAdjustment = 0.0,
  }) {
    var eff = w.feelsLike;
    if (heartRate >= 120) {
      eff += 5;
    } else if (heartRate >= 100) {
      eff += 3;
    }
    final rawEff = eff;
    final personalEff = eff - personalOffset;

    // PMV hesabı (fiziksel temel + çevrimiçi ML kalıntısı)
    final basePmv = (personalEff - 21.5) / 4.2;
    final pmv = (basePmv + mlAdjustment).clamp(-3.0, 3.0).toDouble();

    // ML düzeltmesini etkin sıcaklık ölçeğine yansıt (1 PMV ≈ 4.2 °C)
    final adjustedEff = personalEff + mlAdjustment * 4.2;

    var raw = 100 - (adjustedEff - _idealTemp).abs() * 4;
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
    if (adjustedEff < 0) {
      headline = 'Kalın Kışlık Kombin';
      detail = 'Termal içlik, kalın mont, bere, atkı ve eldiven giyin.';
      outfit.addAll(const [
        OutfitItem('Kalın Mont', category: 'Dış Katman', asset: _mont, clo: 0.45),
        OutfitItem('Termal + Kazak', category: 'Üst Katman', asset: _kazak, clo: 0.35),
        OutfitItem('Uzun Pantolon', category: 'Alt Katman', asset: _pantolon, clo: 0.25),
        OutfitItem('Kapalı Ayakkabı', category: 'Ayakkabı', asset: _bot, clo: 0.05),
        OutfitItem('Atkı', category: 'Aksesuar', asset: _atki, emoji: '🧣', clo: 0.05),
        OutfitItem('Eldiven', category: 'Aksesuar', asset: _eldiven, emoji: '🧤', clo: 0.05),
      ]);
    } else if (adjustedEff < 8) {
      headline = 'Kışlık Mont ve Kazak';
      detail = 'Mont, kalın kazak ve bere önerilir; katmanlı giyinmek ısıyı korur.';
      outfit.addAll(const [
        OutfitItem('Kışlık Mont', category: 'Dış Katman', asset: _mont, clo: 0.40),
        OutfitItem('Kalın Kazak', category: 'Üst Katman', asset: _kazak, clo: 0.30),
        OutfitItem('Uzun Pantolon', category: 'Alt Katman', asset: _pantolon, clo: 0.25),
        OutfitItem('Kapalı Ayakkabı', category: 'Ayakkabı', asset: _bot, clo: 0.05),
        OutfitItem('Atkı', category: 'Aksesuar', asset: _atki, emoji: '🧣', clo: 0.05),
      ]);
    } else if (adjustedEff < 14) {
      headline = 'Mont veya Kalın Ceket';
      detail = 'Uzun kollu bir üstün üzerine mont ya da kalın ceket yeterli olur.';
      outfit.addAll(const [
        OutfitItem('Mont', category: 'Dış Katman', asset: _mont, clo: 0.35),
        OutfitItem('Uzun Kollu', category: 'Üst Katman', asset: _kazak, clo: 0.25),
        OutfitItem('Uzun Pantolon', category: 'Alt Katman', asset: _pantolon, clo: 0.20),
        OutfitItem('Kapalı Ayakkabı', category: 'Ayakkabı', asset: _bot, clo: 0.04),
      ]);
    } else if (adjustedEff < 19) {
      headline = 'Hafif Ceket ve Uzun Kol';
      detail = 'Uzun kollu tişört veya ince kazak üzerine hafif ceket ya da hırka alın.';
      outfit.addAll(const [
        OutfitItem('İnce Mont', category: 'Dış Katman', asset: _ceket, clo: 0.25),
        OutfitItem('Uzun Kollu Tişört', category: 'Üst Katman', asset: _kazak, clo: 0.20),
        OutfitItem('Uzun Pantolon', category: 'Alt Katman', asset: _pantolon, clo: 0.20),
        OutfitItem('Spor Ayakkabı', category: 'Ayakkabı', asset: _sporAyakkabi, clo: 0.04),
      ]);
    } else if (adjustedEff < 25) {
      headline = 'Rahat Günlük Kıyafet';
      detail = 'Tişört veya ince uzun kollu yeterli; akşam için yanınızda ince bir hırka olsun.';
      outfit.addAll(const [
        OutfitItem('Tişört', category: 'Üst Katman', asset: _tisort, clo: 0.15),
        OutfitItem('Pantolon', category: 'Alt Katman', asset: _pantolon, clo: 0.20),
        OutfitItem('Spor Ayakkabı', category: 'Ayakkabı', asset: _sporAyakkabi, clo: 0.04),
      ]);
    } else if (adjustedEff < 30) {
      headline = 'Hafif ve Pamuklu';
      detail = 'Terletmeyen pamuklu tişört ve ince kumaşlar tercih edin.';
      outfit.addAll(const [
        OutfitItem('Pamuklu Tişört', category: 'Üst Katman', asset: _tisort, clo: 0.12),
        OutfitItem('İnce Pantolon / Şort', category: 'Alt Katman', asset: _pantolon, clo: 0.12),
        OutfitItem('Hafif Ayakkabı', category: 'Ayakkabı', asset: _sporAyakkabi, clo: 0.03),
      ]);
    } else {
      headline = 'Çok Hafif ve Açık Renk';
      detail = 'Bol, açık renkli ve nefes alan kumaşlar giyin.';
      outfit.addAll(const [
        OutfitItem('Açık Renk Tişört', category: 'Üst Katman', asset: _tisort, clo: 0.10),
        OutfitItem('Şort / Keten', category: 'Alt Katman', asset: _sort, clo: 0.08),
        OutfitItem('Hafif Ayakkabı', category: 'Ayakkabı', asset: _sporAyakkabi, clo: 0.03),
      ]);
    }
    if (w.isRainy) {
      outfit.add(const OutfitItem('Şemsiye', category: 'Aksesuar', asset: _semsiye, emoji: '☂️'));
    }
    if (w.uvIndex >= 6) {
      outfit.add(const OutfitItem('Güneş Gözlüğü', category: 'Koruma', asset: _gozluk, emoji: '🕶️'));
      outfit.add(const OutfitItem('Güneş Kremi', category: 'Koruma', asset: _gunesKremi, emoji: '🧴'));
    }

    // --- Isıl his ---
    String sensation;
    if (adjustedEff < 5) {
      sensation = 'Çok Soğuk';
    } else if (adjustedEff < 14) {
      sensation = 'Soğuk';
    } else if (adjustedEff < 19) {
      sensation = 'Serin';
    } else if (adjustedEff <= 25) {
      sensation = 'Nötr (İdeal)';
    } else if (adjustedEff <= 30) {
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
    if (adjustedEff >= 30) tips.add('Bol su için, öğle sıcağından kaçının.');

    // --- Risk ---
    final reasons = <String>[];
    if (adjustedEff <= 8) reasons.add('Soğuk nedeniyle üşüme riski var; kat kat giyinin.');
    if (adjustedEff >= 30) {
      reasons.add('Sıcak nedeniyle bitkinlik ve susuzluk riski var; bol su için, gölgede kalın.');
    }
    if (w.uvIndex >= 6) reasons.add('UV ışınları yüksek; güneşten korunun.');
    if (aqi > 60) reasons.add('Hava kalitesi düşük; açık havada uzun kalmayın.');
    if (w.windSpeed >= 14) reasons.add('Rüzgar çok kuvvetli; rüzgar kesici giyin.');

    RiskLevel risk = RiskLevel.low;
    if (adjustedEff <= -5 || adjustedEff >= 35 || w.uvIndex >= 8 || aqi > 80) {
      risk = RiskLevel.high;
    } else if (reasons.isNotEmpty) {
      risk = RiskLevel.medium;
    }
    final String riskLabel;
    switch (risk) {
      case RiskLevel.low:
        riskLabel = 'Düşük';
        break;
      case RiskLevel.medium:
        riskLabel = 'Orta';
        break;
      case RiskLevel.high:
        riskLabel = 'Yüksek';
        break;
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
        'Etkin sıcaklık ${adjustedEff.round()}°C; konfor aralığı (≈22°C) ile farkına göre katmanlar seçildi.';

    final personalNote = personalOffset.abs() >= 0.5
        ? ' Geri bildirimlerinizden öğrenilen kişisel eşiğiniz (${(22 + personalOffset).toStringAsFixed(1)}°C) kullanıldı.'
        : '';
    final mlNote = mlAdjustment.abs() >= 0.05
        ? ' Çevrimiçi makine öğrenmesi modeli (${mlAdjustment >= 0 ? '+' : ''}${mlAdjustment.toStringAsFixed(2)} PMV) uygulandı.'
        : '';

    return ComfortAdvice(
      score: score,
      pmv: double.parse(pmv.toStringAsFixed(2)),
      level: level,
      sensation: sensation,
      summary: summary,
      headline: headline,
      detail: detail,
      tips: tips,
      outfit: outfit,
      reason: reason + personalNote + mlNote,
      risk: risk,
      riskLabel: riskLabel,
      riskMessage: riskMessage,
      effTemp: rawEff,
      personalOffset: personalOffset,
      mlAdjustment: mlAdjustment,
      icon: icon,
      color: color,
    );
  }
}