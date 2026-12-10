import 'package:flutter/material.dart';

import '../models/weather_model.dart';

enum RiskLevel { low, medium, high }

class OutfitItem {
  final String category;
  final String name;
  final String label;
  final String emoji;
  final String? asset;
  final double clo;

  const OutfitItem({
    required this.category,
    required this.name,
    required this.label,
    required this.emoji,
    this.asset,
    required this.clo,
  });
}

class ComfortAdvice {
  final int score;
  final double pmv;
  final String level;
  final String sensation;
  final String headline;
  final String summary;
  final String reason;
  final String detail;
  final Color color;
  final IconData icon;
  final RiskLevel riskLevel;
  final RiskLevel risk;
  final String riskLabel;
  final String riskMessage;
  final List<String> tips;
  final List<OutfitItem> outfits;
  final List<OutfitItem> outfit;

  const ComfortAdvice({
    required this.score,
    required this.pmv,
    required this.level,
    required this.sensation,
    required this.headline,
    required this.summary,
    required this.reason,
    required this.detail,
    required this.color,
    required this.icon,
    required this.riskLevel,
    required this.risk,
    required this.riskLabel,
    required this.riskMessage,
    required this.tips,
    required this.outfits,
    required this.outfit,
  });
}

class ComfortService {
  static ComfortAdvice evaluate(
    WeatherModel weather, {
    int heartRate = 72,
    double personalOffset = 0.0,
    double mlAdjustment = 0.0,
  }) {
    final hrFactor = ((heartRate - 72) / 55.0).clamp(-0.45, 0.75);
    final baseTemp = weather.feelsLike;
    final rawPmv =
        ((baseTemp - 21.5) / 4.2) + hrFactor * 0.45 + personalOffset + mlAdjustment;
    final pmv = rawPmv.clamp(-3.0, 3.0);

    final score = (100 - (pmv.abs() * 34)).round().clamp(5, 100);

    String sensation;
    if (pmv <= -2.0) {
      sensation = 'Çok Soğuk';
    } else if (pmv <= -0.8) {
      sensation = 'Serin / Hafif Üşüme';
    } else if (pmv < 0.8) {
      sensation = 'Nötr / Konforlu';
    } else if (pmv < 2.0) {
      sensation = 'Ilık / Hafif Sıcak';
    } else {
      sensation = 'Çok Sıcak / Isıl Stres';
    }

    final RiskLevel risk;
    final String level;
    final String riskLabel;
    final String riskMessage;
    final Color color;
    final IconData icon;

    if (score >= 72) {
      risk = RiskLevel.low;
      level = 'İdeal Konfor';
      riskLabel = 'Düşük Risk';
      riskMessage = 'Isıl konfor dengeniz güvenli aralıkta.';
      color = Colors.green;
      icon = Icons.check_circle_outline;
    } else if (score >= 45) {
      risk = RiskLevel.medium;
      level = 'Dikkat';
      riskLabel = 'Orta Risk';
      riskMessage = 'Ortam sıcaklığı ve aktivite düzeyine göre katman ayarı gerekebilir.';
      color = Colors.orange;
      icon = Icons.warning_amber_rounded;
    } else {
      risk = RiskLevel.high;
      level = 'Yüksek Isıl Stres';
      riskLabel = 'Yüksek Risk';
      riskMessage = 'Aşırı sıcaklık veya soğuk etkisi görülebilir; koruyucu önlem alın.';
      color = Colors.redAccent;
      icon = Icons.thermostat_auto;
    }

    final List<OutfitItem> outfits;
    final List<String> tips = [];
    final String headline;
    final String reason;

    if (pmv < -0.8) {
      headline = 'Katmanlı ve rüzgar kesen giyim tercih edin';
      reason =
          'Hissedilen sıcaklık ${baseTemp.round()}°C ve nabız $heartRate bpm seviyesinde; ısı kaybını sınırlamak için yalıtım önerilir.';
      outfits = const [
        OutfitItem(
          category: 'Üst Katman',
          name: 'Termal veya kalın triko kazak',
          label: 'Triko / Kazak',
          emoji: '🧥',
          clo: 0.35,
        ),
        OutfitItem(
          category: 'Dış Katman',
          name: 'Rüzgar kesen mont',
          label: 'Mont / Kaban',
          emoji: '🧤',
          clo: 0.45,
        ),
        OutfitItem(
          category: 'Alt Katman',
          name: 'Kalın kumaş pantolon',
          label: 'Uzun Pantolon',
          emoji: '👖',
          clo: 0.25,
        ),
      ];
      tips.add('Boyun ve bilek bölgelerini kapalı tutun.');
      if (weather.windSpeed * 3.6 >= 20) {
        tips.add('Rüzgar hızı yüksek; rüzgar kesici dış katman kullanın.');
      }
    } else if (pmv > 0.8) {
      headline = 'Hafif ve nefes alan kıyafet seçin';
      reason =
          'Hissedilen sıcaklık ${baseTemp.round()}°C, nem \%${weather.humidity} ve nabız $heartRate bpm; terleme ve ısı yükünü azaltacak seçimler uygundur.';
      outfits = const [
        OutfitItem(
          category: 'Üst Katman',
          name: 'İnce pamuklu tişört',
          label: 'Pamuklu Tişört',
          emoji: '👕',
          clo: 0.15,
        ),
        OutfitItem(
          category: 'Alt Katman',
          name: 'Hafif keten alt',
          label: 'Hafif Pantolon',
          emoji: '🩳',
          clo: 0.10,
        ),
        OutfitItem(
          category: 'Koruma',
          name: 'Güneş koruması',
          label: 'Şapka / Gözlük',
          emoji: '🕶️',
          clo: 0.05,
        ),
      ];
      tips.add('Su tüketimini ihmal etmeyin.');
      if (weather.uvIndex >= 6) {
        tips.add('UV indeksi yüksek (${weather.uvIndex.round()}); güneşten korunun.');
      }
    } else {
      headline = 'Dengeli ve konforlu bir giyim kombinasyonu uygun';
      reason =
          'Hissedilen sıcaklık ${baseTemp.round()}°C ve nabız $heartRate bpm ile konfor bandındasınız.';
      outfits = const [
        OutfitItem(
          category: 'Üst Katman',
          name: 'İnce uzun kollu üst',
          label: 'Gömlek / Sweatshirt',
          emoji: '👔',
          clo: 0.25,
        ),
        OutfitItem(
          category: 'Alt Katman',
          name: 'Rahat pantolon',
          label: 'Kumaş Pantolon',
          emoji: '👖',
          clo: 0.20,
        ),
      ];
      tips.add('Akşam serinliğine karşı ince bir üst katman bulundurun.');
    }

    return ComfortAdvice(
      score: score,
      pmv: double.parse(pmv.toStringAsFixed(2)),
      level: level,
      sensation: sensation,
      headline: headline,
      summary: headline,
      reason: reason,
      detail: reason,
      color: color,
      icon: icon,
      riskLevel: risk,
      risk: risk,
      riskLabel: riskLabel,
      riskMessage: riskMessage,
      tips: tips,
      outfits: outfits,
      outfit: outfits,
    );
  }
}