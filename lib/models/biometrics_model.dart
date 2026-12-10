class Biometrics {
  final bool connected;
  final int heartRate;
  final double bodyTemp;
  final int stress; // 0-100 tahmini stres skoru (0 = veri yok)
  final int hrv; // Destekleyen saatler için opsiyonel RMSSD (ms)
  final int steps;
  final double activeCalories;
  final int activeMinutes;
  final double sleepHours;
  final DateTime updatedAt;
  final String sourceLabel;

  const Biometrics({
    required this.connected,
    required this.heartRate,
    required this.bodyTemp,
    required this.stress,
    this.hrv = 0,
    required this.steps,
    required this.activeCalories,
    required this.activeMinutes,
    required this.sleepHours,
    required this.updatedAt,
    required this.sourceLabel,
  });

  /// Simülasyon tamamen kaldırıldığı için her zaman false döner.
  bool get simulated => false;

  factory Biometrics.disconnected() => Biometrics(
        connected: false,
        heartRate: 0,
        bodyTemp: 0.0,
        stress: 0,
        hrv: 0,
        steps: 0,
        activeCalories: 0,
        activeMinutes: 0,
        sleepHours: 0,
        updatedAt: DateTime.now(),
        sourceLabel: 'Saat bağlı değil',
      );

  String get stressLabel {
    if (stress <= 0) return 'Veri yok';
    if (stress < 30) return 'Düşük';
    if (stress < 60) return 'Ilımlı';
    if (stress < 80) return 'Orta';
    return 'Yüksek';
  }
}