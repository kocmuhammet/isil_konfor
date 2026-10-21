/// Bir saatlik ortalama ölçüm.
class HourStat {
  final int hour;
  final double? score; // konfor skoru (hava verisi yoksa null)
  final double hr;
  final double hrv;
  final double temp; // vücut sıcaklığı
  final int steps;
  final bool simulated; // örnek (simülasyon) veri mi?

  const HourStat({
    required this.hour,
    required this.score,
    required this.hr,
    required this.hrv,
    required this.temp,
    required this.steps,
    required this.simulated,
  });
}

/// Bir günün özeti.
class DayStat {
  final DateTime date;
  final bool hasData;
  final double? score;
  final double hr;
  final double hrv;
  final double temp;
  final int steps;
  final double sleep; // saat (şimdilik simülasyon)
  final bool simulated;

  const DayStat({
    required this.date,
    required this.hasData,
    this.score,
    this.hr = 0,
    this.hrv = 0,
    this.temp = 0,
    this.steps = 0,
    this.sleep = 0,
    this.simulated = false,
  });
}
