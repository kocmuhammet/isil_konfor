class Biometrics {
  final bool connected;
  final int heartRate;
  final double bodyTemp;
  final int hrv; // Destekleyen saatler için opsiyonel RMSSD (ms)
  final int steps;
  final double activeCalories;
  final int activeMinutes;
  final double sleepHours;
  final DateTime updatedAt;
  final String sourceLabel;
  final String diagnosticNote;

  const Biometrics({
    required this.connected,
    required this.heartRate,
    required this.bodyTemp,
    this.hrv = 0,
    required this.steps,
    required this.activeCalories,
    required this.activeMinutes,
    required this.sleepHours,
    required this.updatedAt,
    required this.sourceLabel,
    this.diagnosticNote = '',
  });

  /// Simülasyon tamamen kaldırıldığı için her zaman false döner.
  bool get simulated => false;

  factory Biometrics.disconnected({String note = ''}) => Biometrics(
        connected: false,
        heartRate: 0,
        bodyTemp: 0.0,
        hrv: 0,
        steps: 0,
        activeCalories: 0,
        activeMinutes: 0,
        sleepHours: 0,
        updatedAt: DateTime.now(),
        sourceLabel: 'Saat bağlı değil',
        diagnosticNote: note,
      );
}