import 'dart:math' as math;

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

/// Kapalı döngü giysi yalıtımı (I_cl) simülasyon sonucu.
class ClothingSimulationResult {
  final double recommendedClo;
  final double selectedClo;
  final double cloDelta;
  final double tempDeltaC;
  final double simulatedPmv;
  final double simulatedPpd;
  final int simulatedScore;
  final String sensation;
  final String interpretation;

  const ClothingSimulationResult({
    required this.recommendedClo,
    required this.selectedClo,
    required this.cloDelta,
    required this.tempDeltaC,
    required this.simulatedPmv,
    required this.simulatedPpd,
    required this.simulatedScore,
    required this.sensation,
    required this.interpretation,
  });

  bool get isModified => cloDelta.abs() >= 0.01;
}

/// Gün içi termal dalgalanma (ΔT) ve proaktif katmanlama analizi (12 saatlik pencere).
class DiurnalThermalAnalysis {
  final double currentFeelsLike;
  final double minFeelsLike;
  final double maxFeelsLike;
  final double swingC; // max - min (°C)
  final double dropFromNowC; // şu andan itibaren beklenen en büyük soğuma (°C)
  final double riseFromNowC; // şu andan itibaren beklenen en büyük ısınma (°C)
  final DateTime? minTime;
  final DateTime? maxTime;
  final bool hasPrecipitationAhead;
  final DateTime? precipitationTime;
  final bool requiresProactiveLayering;
  final String badgeLabel;
  final String advisoryTitle;
  final String advisoryMessage;

  const DiurnalThermalAnalysis({
    required this.currentFeelsLike,
    required this.minFeelsLike,
    required this.maxFeelsLike,
    required this.swingC,
    required this.dropFromNowC,
    required this.riseFromNowC,
    this.minTime,
    this.maxTime,
    this.hasPrecipitationAhead = false,
    this.precipitationTime,
    required this.requiresProactiveLayering,
    required this.badgeLabel,
    required this.advisoryTitle,
    required this.advisoryMessage,
  });
}

/// Konfor analizinin sonucu (ASHRAE 55 + Uyku/HRV Termoregülasyon + Kişisel Eşik + Online Ridge SGD ML + ΔT DSS).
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
  final double thermoregulationShiftC; // Uyku borcu ve HRV kaynaklı °C kayması
  final int hrv; // ms (0 = veri yok)
  final double sleepHours; // saat (0 = veri yok)
  final DiurnalThermalAnalysis? diurnal; // 12 saatlik ΔT ve proaktif katman analizi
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
    this.thermoregulationShiftC = 0.0,
    this.hrv = 0,
    this.sleepHours = 0.0,
    this.diurnal,
    required this.icon,
    required this.color,
  })  : outfits = outfit,
        riskLevel = risk;

  /// Önerilen kombinin toplam ısıl yalıtım direnci (clo).
  double get totalClo => outfit.fold<double>(0.0, (sum, item) => sum + item.clo);

  /// ISO 7730 standardına göre Beklenen Memnuniyetsizlik Yüzdesi (PPD %).
  double get ppd => ComfortService.calculatePpd(pmv);
}

/// Hibrit ısıl konfor modeli:
///
/// 1. Etkin sıcaklık = hissedilen sıcaklık (nem ve rüzgarı içerir)
///    + aktivite/nabız metabolik düzeltmesi.
/// 2. Otonom termoregülasyon = uyku borcu (<7.0 sa) ve düşük HRV (<35 ms)
///    kaynaklı soğuk hassasiyeti kaydırması ([-1.2 °C, 0.0 °C]).
/// 3. Fiziksel PMV = (etkin sıcaklık - kişisel eşik + termoregülasyon - 21.5) / 4.2 + ML düzeltmesi.
/// 4. ISO 7730 PPD = 100 - 95 * exp(-0.03353 * PMV^4 - 0.2179 * PMV^2).
/// 5. Öngörücü DSS = 12 saatlik ΔT dalgalanmasına göre proaktif katmanlama uyarısı.
class ComfortService {
  ComfortService._();

  static const double _idealTemp = 22.0;

  /// 1.0 clo ısıl direnç değişiminin etkin sıcaklık karşılığı (°C/clo).
  static const double _degreesPerClo = 6.5;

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

  /// Simülatörde kullanıcının kombinine ekleyebileceği isteğe bağlı katmanlar.
  static const List<OutfitItem> optionalLayers = [
    OutfitItem('Termal İçlik', category: 'Ek Katman', asset: _kazak, clo: 0.20),
    OutfitItem('Polar / Hırka', category: 'Ek Katman', asset: _ceket, clo: 0.22),
    OutfitItem('İnce Rüzgarlık', category: 'Ek Katman', asset: _mont, clo: 0.18),
  ];

  /// ISO 7730 / ASHRAE 55 Predicted Percentage of Dissatisfied (PPD %) denklemi.
  static double calculatePpd(double pmv) {
    final p2 = pmv * pmv;
    final p4 = p2 * p2;
    final ppd = 100.0 - 95.0 * math.exp(-0.03353 * p4 - 0.2179 * p2);
    return ppd.clamp(5.0, 100.0).toDouble();
  }

  /// Seçilen kıyafet kombininin toplam clo değerine göre PMV, PPD ve skoru simüle eder.
  static ClothingSimulationResult simulateClothing({
    required WeatherModel weather,
    required ComfortAdvice baseAdvice,
    required double selectedClo,
  }) {
    final recommendedClo = baseAdvice.totalClo;
    final cloDelta = selectedClo - recommendedClo;
    final tempDeltaC = cloDelta * _degreesPerClo;

    final simulatedPmv =
        (baseAdvice.pmv + tempDeltaC / 4.2).clamp(-3.0, 3.0).toDouble();
    final simulatedPpd = calculatePpd(simulatedPmv);

    final baseAdjEff = (baseAdvice.effTemp -
            baseAdvice.personalOffset +
            baseAdvice.thermoregulationShiftC) +
        baseAdvice.mlAdjustment * 4.2;
    final simAdjEff = baseAdjEff + tempDeltaC;

    var raw = 100.0 - (simAdjEff - _idealTemp).abs() * 4.0;
    if (weather.uvIndex >= 8) {
      raw -= 10;
    } else if (weather.uvIndex >= 6) {
      raw -= 5;
    }
    final aqi = weather.aqi ?? 0;
    if (aqi > 60) {
      raw -= 10;
    } else if (aqi > 40) {
      raw -= 5;
    }
    if (weather.isRainy || weather.isSnowy) raw -= 5;
    final simulatedScore = raw.clamp(0, 100).round();

    final sensation = _sensationFromTemp(simAdjEff);

    String interpretation;
    if (cloDelta.abs() < 0.01) {
      interpretation =
          'Önerilen baz kombin seçili (${recommendedClo.toStringAsFixed(2)} clo). Memnuniyetsizlik oranı (PPD) %${simulatedPpd.toStringAsFixed(1)}.';
    } else if (cloDelta < 0) {
      interpretation =
          'Yalıtım ${cloDelta.abs().toStringAsFixed(2)} clo azaldı (${tempDeltaC.toStringAsFixed(1)}°C serinleme etkisi). '
          '${simulatedPmv < -0.5 ? 'Üşüme riski artabilir.' : 'Sıcak havalarda ferahlık sağlar.'}';
    } else {
      interpretation =
          'Yalıtım +${cloDelta.toStringAsFixed(2)} clo arttı (+${tempDeltaC.toStringAsFixed(1)}°C ısı koruması). '
          '${simulatedPmv > 0.7 ? 'Terleme riski oluşabilir.' : 'Soğuğa karşı koruma güçlendi.'}';
    }

    return ClothingSimulationResult(
      recommendedClo: recommendedClo,
      selectedClo: selectedClo,
      cloDelta: cloDelta,
      tempDeltaC: tempDeltaC,
      simulatedPmv: double.parse(simulatedPmv.toStringAsFixed(2)),
      simulatedPpd: double.parse(simulatedPpd.toStringAsFixed(1)),
      simulatedScore: simulatedScore,
      sensation: sensation,
      interpretation: interpretation,
    );
  }

  /// Önümüzdeki 12 saatlik penceredeki sıcaklık dalgalanmasını (ΔT) analiz eder.
  static DiurnalThermalAnalysis? analyzeDiurnal(WeatherModel w) {
    if (w.hourly.isEmpty) return null;

    var minPt = w.hourly.first;
    var maxPt = w.hourly.first;
    HourlyWeatherPoint? precipPt;

    for (final pt in w.hourly) {
      if (pt.feelsLike < minPt.feelsLike) minPt = pt;
      if (pt.feelsLike > maxPt.feelsLike) maxPt = pt;
      if (precipPt == null && (pt.isRainy || pt.isSnowy)) {
        precipPt = pt;
      }
    }

    final minFeels = math.min(w.feelsLike, minPt.feelsLike);
    final maxFeels = math.max(w.feelsLike, maxPt.feelsLike);
    final swingC = maxFeels - minFeels;
    final dropFromNow = math.max(0.0, w.feelsLike - minPt.feelsLike);
    final riseFromNow = math.max(0.0, maxPt.feelsLike - w.feelsLike);
    final newPrecipAhead = precipPt != null && !w.isRainy && !w.isSnowy;

    final requiresProactive =
        swingC >= 5.5 || dropFromNow >= 4.5 || riseFromNow >= 5.5 || newPrecipAhead;

    String fmtHour(DateTime dt) => '${dt.hour.toString().padLeft(2, '0')}:00';

    String title;
    String message;
    if (dropFromNow >= 4.5) {
      title = 'Akşam / İlerleyen Saatlerde Soğuma Bekleniyor';
      message =
          'Saat ${fmtHour(minPt.time)} civarı hissedilen sıcaklık ${dropFromNow.toStringAsFixed(1)}°C düşerek '
          '${minPt.feelsLike.round()}°C seviyesine inecek. Yanınıza çıkarılabilir bir ara katman (hırka/ince ceket) alın.';
    } else if (riseFromNow >= 5.5) {
      title = 'Gün İçinde Belirgin Isınma Bekleniyor';
      message =
          'Saat ${fmtHour(maxPt.time)} civarı hissedilen sıcaklık +${riseFromNow.toStringAsFixed(1)}°C artarak '
          '${maxPt.feelsLike.round()}°C olacak. Terlemeyi önlemek için kolay çıkarılabilir katmanlı giyinin.';
    } else if (swingC >= 5.5) {
      title = 'Yüksek Gün İçi Sıcaklık Farkı (ΔT = ${swingC.toStringAsFixed(1)}°C)';
      message =
          'Önümüzdeki 12 saatte hissedilen sıcaklık ${minFeels.round()}°C ile ${maxFeels.round()}°C arasında değişecek. '
          'Gün boyu konfor için soğan kabuğu (katmanlı) giyim tercih edin.';
    } else if (newPrecipAhead) {
      title = 'İlerleyen Saatlerde Yağış Geçişi Var';
      message =
          'Saat ${fmtHour(precipPt.time)} civarı yağış bekleniyor. Dışarı çıkarken yanınıza şemsiye veya suya dayanıklı dış katman alın.';
    } else {
      title = '12 Saatlik Termal Seyir Dengeli';
      message =
          'Önümüzdeki 12 saatte hissedilen sıcaklık ${minFeels.round()}°C – ${maxFeels.round()}°C aralığında dengeli seyrediyor (ΔT = ${swingC.toStringAsFixed(1)}°C).';
    }

    return DiurnalThermalAnalysis(
      currentFeelsLike: w.feelsLike,
      minFeelsLike: minFeels,
      maxFeelsLike: maxFeels,
      swingC: double.parse(swingC.toStringAsFixed(1)),
      dropFromNowC: double.parse(dropFromNow.toStringAsFixed(1)),
      riseFromNowC: double.parse(riseFromNow.toStringAsFixed(1)),
      minTime: minPt.time,
      maxTime: maxPt.time,
      hasPrecipitationAhead: precipPt != null,
      precipitationTime: precipPt?.time,
      requiresProactiveLayering: requiresProactive,
      badgeLabel: requiresProactive ? 'Katmanlı Giyim Önerisi' : 'Dengeli Seyir',
      advisoryTitle: title,
      advisoryMessage: message,
    );
  }

  static String _sensationFromTemp(double t) {
    if (t < 5) return 'Çok Soğuk';
    if (t < 14) return 'Soğuk';
    if (t < 19) return 'Serin';
    if (t <= 25) return 'Nötr (İdeal)';
    if (t <= 30) return 'Sıcak';
    return 'Çok Sıcak';
  }

  /// [personalOffset]: geri bildirimlerden öğrenilen kişisel ısıl eşik kaydırması (°C).
  /// [mlAdjustment]: Online Ridge SGD modelinin PMV düzeltmesi (-0.8 .. +0.8).
  /// [hrv]: RMSSD kalp hızı değişkenliği (ms), 0 ise veri yok.
  /// [sleepHours]: Son gece uyku süresi (saat), 0 ise veri yok.
  static ComfortAdvice evaluate(
    WeatherModel w, {
    int heartRate = 72,
    double personalOffset = 0.0,
    double mlAdjustment = 0.0,
    int hrv = 0,
    double sleepHours = 0.0,
  }) {
    var eff = w.feelsLike;
    if (heartRate >= 120) {
      eff += 5;
    } else if (heartRate >= 100) {
      eff += 3;
    }
    final rawEff = eff;

    // Uyku borcu ve düşük HRV kaynaklı otonom termoregülasyon düzeltmesi
    double sleepShift = 0.0;
    if (sleepHours > 0 && sleepHours < 7.0) {
      final deficit = (7.0 - sleepHours).clamp(0.0, 4.0);
      sleepShift = -deficit * 0.22;
    }
    double hrvShift = 0.0;
    if (hrv > 0 && hrv < 35) {
      final fatigueRatio = ((35 - hrv) / 25.0).clamp(0.0, 1.0);
      hrvShift = -fatigueRatio * 0.45;
    }
    final thermoregulationShiftC = double.parse(
      (sleepShift + hrvShift).clamp(-1.2, 0.0).toStringAsFixed(2),
    );

    final personalEff = eff - personalOffset + thermoregulationShiftC;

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

    // --- 12 Saatlik Gün İçi Dalgalanma Analizi ---
    final diurnal = analyzeDiurnal(w);

    // --- Isıl his ---
    final sensation = _sensationFromTemp(adjustedEff);

    // --- İpuçları ---
    final tips = <String>[];
    if (diurnal != null && diurnal.requiresProactiveLayering) {
      tips.add(diurnal.advisoryMessage);
    }
    if (heartRate >= 100) {
      tips.add('Nabzınız yüksek: vücut ısınacağı için bir kat daha ince giyinin.');
    }
    if (thermoregulationShiftC.abs() >= 0.1) {
      tips.add(
        'Uyku/HRV verilerinize göre otonom yorgunluk tespit edildi; soğuğa karşı hassasiyetiniz arttığı için ekstra katman koruyucu olur.',
      );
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

    final totalClo = outfit.fold<double>(0.0, (s, e) => s + e.clo);
    final ppdVal = calculatePpd(pmv);

    final reason =
        'Hissedilen sıcaklık ${w.feelsLike.round()}°C, nem %${w.humidity}, rüzgar ${(w.windSpeed * 3.6).round()} km/sa. '
        '${heartRate >= 100 ? 'Nabzınız $heartRate bpm olduğu için vücut ısı üretiminiz yüksek kabul edildi. ' : 'Nabzınız $heartRate bpm ile dinlenme düzeyinde. '}'
        'Etkin sıcaklık ${adjustedEff.round()}°C için toplam ${totalClo.toStringAsFixed(2)} clo yalıtım seçildi (ISO 7730 PPD: %${ppdVal.toStringAsFixed(1)}).';

    final thermoParts = <String>[];
    if (sleepHours > 0 && sleepHours < 7.0) {
      thermoParts.add('uyku ${sleepHours.toStringAsFixed(1)} sa');
    }
    if (hrv > 0 && hrv < 35) {
      thermoParts.add('HRV $hrv ms');
    }
    final thermoNote = thermoregulationShiftC.abs() >= 0.1
        ? ' Otonom termoregülasyon düzeltmesi (${thermoParts.join(', ')}) ile etkin sıcaklık ${thermoregulationShiftC.toStringAsFixed(1)}°C kaydırıldı.'
        : '';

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
      reason: reason + thermoNote + personalNote + mlNote,
      risk: risk,
      riskLabel: riskLabel,
      riskMessage: riskMessage,
      effTemp: rawEff,
      personalOffset: personalOffset,
      mlAdjustment: mlAdjustment,
      thermoregulationShiftC: thermoregulationShiftC,
      hrv: hrv,
      sleepHours: sleepHours,
      diurnal: diurnal,
      icon: icon,
      color: color,
    );
  }
}