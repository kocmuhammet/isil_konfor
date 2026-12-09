/// Akıllı saatten (Health Connect) veya simülasyon/yedek kaynaktan gelen biyometrik ölçüm.
class Biometrics {
  final int heartRate; // bpm
  final double bodyTemp; // °C (Open-Meteo + nabız/aktivite ile türetilmiş tahmini değer)
  final int hrv; // ms
  final bool simulated; // Redmi Watch 5 Lite / Health Connect verisi gelince false olur
  final DateTime updatedAt;
  final int? steps; // Health Connect üzerinden okunan adım sayısı (opsiyonel)
  final double? activeCalories; // kcal (opsiyonel)
  final String sourceLabel; // Örn: "Redmi Watch 5 Lite (Health Connect)" veya "Simülasyon"

  const Biometrics({
    required this.heartRate,
    required this.bodyTemp,
    required this.hrv,
    required this.simulated,
    required this.updatedAt,
    this.steps,
    this.activeCalories,
    this.sourceLabel = 'Simülasyon',
  });

  Biometrics copyWith({
    int? heartRate,
    double? bodyTemp,
    int? hrv,
    bool? simulated,
    DateTime? updatedAt,
    int? steps,
    double? activeCalories,
    String? sourceLabel,
  }) =>
      Biometrics(
        heartRate: heartRate ?? this.heartRate,
        bodyTemp: bodyTemp ?? this.bodyTemp,
        hrv: hrv ?? this.hrv,
        simulated: simulated ?? this.simulated,
        updatedAt: updatedAt ?? this.updatedAt,
        steps: steps ?? this.steps,
        activeCalories: activeCalories ?? this.activeCalories,
        sourceLabel: sourceLabel ?? this.sourceLabel,
      );
}