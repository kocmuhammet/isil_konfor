import '../utils/tr_date.dart';

enum Period { day, week, month }

extension PeriodDays on Period {
  int get days {
    switch (this) {
      case Period.day:
        return 1;
      case Period.week:
        return 7;
      case Period.month:
        return 30;
    }
  }

  String get label {
    switch (this) {
      case Period.day:
        return 'Gün';
      case Period.week:
        return 'Hafta';
      case Period.month:
        return 'Ay';
    }
  }
}

class PeriodSel {
  final Period period;
  final DateTime anchor;

  const PeriodSel({required this.period, required this.anchor});
}

extension PeriodSelX on PeriodSel {
  DateTime get start => addDays(anchor, -(period.days - 1));
  bool get isCurrent => !anchor.isBefore(dateOnly(DateTime.now()));
}

class HourStat {
  final int hour;
  final double? score;
  final double hr;
  final double stress;
  final double hrv;
  final double temp;
  final int steps;
  final double calories;
  final int activeMinutes;
  final bool simulated;
  final String? voteLabel;

  const HourStat({
    required this.hour,
    this.score,
    required this.hr,
    this.stress = 0,
    this.hrv = 0,
    required this.temp,
    required this.steps,
    this.calories = 0,
    this.activeMinutes = 0,
    this.simulated = false,
    this.voteLabel,
  });
}

class DayStat {
  final DateTime date;
  final bool hasData;
  final double? score;
  final double hr;
  final double stress;
  final double hrv;
  final double temp;
  final int steps;
  final double calories;
  final int activeMinutes;
  final double sleep;
  final bool simulated;
  final int feedbackCount;

  const DayStat({
    required this.date,
    required this.hasData,
    this.score,
    this.hr = 0,
    this.stress = 0,
    this.hrv = 0,
    this.temp = 0,
    this.steps = 0,
    this.calories = 0,
    this.activeMinutes = 0,
    this.sleep = 0,
    this.simulated = false,
    this.feedbackCount = 0,
  });
}