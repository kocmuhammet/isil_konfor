enum Period {
  day('Günlük', 1),
  week('Haftalık', 7),
  month('Aylık', 30);

  final String label;
  final int days;
  const Period(this.label, this.days);
}

class PeriodSel {
  final Period period;
  final DateTime anchor;

  const PeriodSel({required this.period, required this.anchor});

  DateTime get start {
    if (period == Period.day) return DateTime(anchor.year, anchor.month, anchor.day);
    return DateTime(anchor.year, anchor.month, anchor.day - (period.days - 1));
  }

  PeriodSel copyWith({Period? period, DateTime? anchor}) => PeriodSel(
        period: period ?? this.period,
        anchor: anchor ?? this.anchor,
      );
}

/// Bir saatlik ortalama ölçüm.
class HourStat {
  final int hour;
  final double? score; // konfor skoru (hava verisi yoksa null)
  final double hr;
  final double hrv;
  final double temp; // vücut sıcaklığı
  final int steps;
  final bool simulated; // örnek (simülasyon) veri mi?
  final String? voteLabel;

  const HourStat({
    required this.hour,
    required this.score,
    required this.hr,
    required this.hrv,
    required this.temp,
    required this.steps,
    required this.simulated,
    this.voteLabel,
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
  final int feedbackCount;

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
    this.feedbackCount = 0,
  });
}