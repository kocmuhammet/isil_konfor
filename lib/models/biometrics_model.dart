/// Akıllı saatten (şimdilik simülasyon) gelen biyometrik ölçüm.
class Biometrics {
  final int heartRate; // bpm
  final double bodyTemp; // °C
  final int hrv; // ms
  final bool simulated; // gerçek cihaz bağlanınca false olacak
  final DateTime updatedAt;

  const Biometrics({
    required this.heartRate,
    required this.bodyTemp,
    required this.hrv,
    required this.simulated,
    required this.updatedAt,
  });
}
