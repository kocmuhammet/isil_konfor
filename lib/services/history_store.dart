import 'dart:math';

import '../models/history_models.dart';
import '../utils/tr_date.dart';

class HistoryStore {
  final Map<DateTime, Map<int, HourStat>> _customHours = {};

  void addSample({
    DateTime? date,
    int? hour,
    double? score,
    double hr = 74,
    double hrv = 58,
    double temp = 36.6,
    int steps = 450,
    bool simulated = true,
    String? voteLabel,
  }) {
    final day = dateOnly(date ?? DateTime.now());
    final h = (hour ?? DateTime.now().hour).clamp(0, 23);
    final dayMap = _customHours.putIfAbsent(day, () => {});
    dayMap[h] = HourStat(
      hour: h,
      score: score,
      hr: hr,
      hrv: hrv,
      temp: temp,
      steps: steps,
      simulated: simulated,
      voteLabel: voteLabel,
    );
  }

  Map<int, HourStat?> hourly(DateTime anchor, {bool demo = false}) {
    final day = dateOnly(anchor);
    final seed = day.year * 10000 + day.month * 100 + day.day;
    final rng = Random(seed);
    final nowHour = DateTime.now().hour;
    final isToday = day == dateOnly(DateTime.now());
    final maxHour = isToday ? nowHour : 23;
    final overrides = _customHours[day];

    final map = <int, HourStat?>{};
    for (var h = 0; h < 24; h++) {
      if (overrides != null && overrides.containsKey(h)) {
        map[h] = overrides[h];
        continue;
      }
      if (!demo && h > maxHour) {
        map[h] = null;
        continue;
      }
      final baseTemp = demo ? (36.4 + sin((h - 6) * pi / 12) * 0.4) : 0.0;
      final hr = demo ? (68.0 + ((h * 3) % 18) + rng.nextInt(7)) : 0.0;
      final hrv = demo ? (52.0 + ((h * 5) % 20) + rng.nextInt(8)) : 0.0;
      final steps = demo ? (h >= 7 && h <= 22 ? 250 + rng.nextInt(900) : 0) : 0;
      final score = demo ? (65.0 + rng.nextInt(28)) : null;

      map[h] = HourStat(
        hour: h,
        score: score,
        hr: double.parse(hr.toStringAsFixed(1)),
        hrv: double.parse(hrv.toStringAsFixed(1)),
        temp: double.parse(baseTemp.toStringAsFixed(1)),
        steps: steps,
        simulated: demo,
        voteLabel: demo && h == 12 ? 'Tam kıvamında' : null,
      );
    }
    return map;
  }

  DayStat dayStat(DateTime anchor, {bool demo = false}) {
    final day = dateOnly(anchor);
    final hours = hourly(day, demo: demo);
    final entries = hours.values.whereType<HourStat>().toList();

    if (entries.isEmpty) {
      return DayStat(
        date: day,
        hasData: false,
        score: null,
        hr: 0,
        hrv: 0,
        temp: 0,
        steps: 0,
        sleep: 0,
        simulated: demo,
        feedbackCount: 0,
      );
    }

    final totalSteps = entries.fold<int>(0, (sum, e) => sum + e.steps);
    final scored = entries.where((e) => e.score != null).toList();
    final double? avgScore = scored.isEmpty
        ? null
        : scored.fold<double>(0, (sum, e) => sum + e.score!) / scored.length;
    final avgTemp = entries.fold<double>(0, (sum, e) => sum + e.temp) / entries.length;
    final avgHr = entries.fold<double>(0, (sum, e) => sum + e.hr) / entries.length;
    final avgHrv = entries.fold<double>(0, (sum, e) => sum + e.hrv) / entries.length;

    return DayStat(
      date: day,
      hasData: true,
      score: avgScore == null ? null : double.parse(avgScore.toStringAsFixed(1)),
      hr: double.parse(avgHr.toStringAsFixed(1)),
      hrv: double.parse(avgHrv.toStringAsFixed(1)),
      temp: double.parse(avgTemp.toStringAsFixed(1)),
      steps: totalSteps,
      sleep: demo ? 7.2 : 0.0,
      simulated: demo,
      feedbackCount: entries.where((e) => e.voteLabel != null).length,
    );
  }

  List<DayStat> days(DateTime anchor, int count, {bool demo = false}) {
    final start = addDays(dateOnly(anchor), -(count - 1));
    return [
      for (var i = 0; i < count; i++) dayStat(addDays(start, i), demo: demo),
    ];
  }
}