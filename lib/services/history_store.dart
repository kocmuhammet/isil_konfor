import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/history_models.dart';
import '../utils/tr_date.dart';

/// Konfor / sağlık geçmişini cihazda saklar.
///
/// Her ~30 sn'de bir örnek eklenir; saatlik ortalamalar tutulur.
/// [demo] açıkken, kaydı olmayan GEÇMİŞ saatler deterministik örnek (simülasyon)
/// veriyle doldurulur ve `simulated: true` işaretlenir; böylece ekranlar ilk
/// günden dolu görünür, gerçek kayıt biriktikçe örnek veri yerini ona bırakır.
class HistoryStore {
  HistoryStore(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;
  static const String _key = 'history_v1';
  Map<String, dynamic> _all = {};

  static int _i(dynamic v) => (v as num?)?.toInt() ?? 0;
  static double _d(dynamic v) => (v as num?)?.toDouble() ?? 0;

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      _all = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      _all = {};
    }
  }

  Future<void> _save() async {
    final limit = addDays(dateOnly(DateTime.now()), -120);
    _all.removeWhere((k, v) {
      final d = DateTime.tryParse(k);
      return d != null && d.isBefore(limit);
    });
    await _prefs.setString(_key, jsonEncode(_all));
  }

  Future<void> clear() async {
    _all = {};
    await _prefs.remove(_key);
  }

  /// Veri dışa aktarma için ham kayıtlar.
  Map<String, dynamic> exportAll() => _all;

  bool get isEmpty => _all.isEmpty;

  // ---------------------------------------------------------------
  // Yazma
  // ---------------------------------------------------------------
  void addSample(
    DateTime t, {
    required int hr,
    required int hrv,
    required double temp,
    required int stepsTotal,
    double? score,
  }) {
    final day = (_all[dayKey(t)] ??= <String, dynamic>{}) as Map<String, dynamic>;
    final hours = (day['h'] ??= <String, dynamic>{}) as Map<String, dynamic>;
    final h = (hours['${t.hour}'] ??= <String, dynamic>{}) as Map<String, dynamic>;

    h['n'] = _i(h['n']) + 1;
    h['hr'] = _d(h['hr']) + hr;
    h['hrv'] = _d(h['hrv']) + hrv;
    h['temp'] = _d(h['temp']) + temp;
    if (score != null) {
      h['sn'] = _i(h['sn']) + 1;
      h['sc'] = _d(h['sc']) + score;
    }

    final prev = day['last'] as int?;
    final delta = prev == null ? 0 : (stepsTotal >= prev ? stepsTotal - prev : stepsTotal);
    day['last'] = stepsTotal;
    day['steps'] = stepsTotal;
    h['st'] = _i(h['st']) + delta;

    _save();
  }

  // ---------------------------------------------------------------
  // Okuma
  // ---------------------------------------------------------------
  List<HourStat?> hourly(DateTime day, {required bool demo}) {
    final now = DateTime.now();
    final d0 = dateOnly(day);
    final isToday = sameDay(d0, now);
    final isFutureDay = d0.isAfter(dateOnly(now));
    final stored = _all[dayKey(d0)] as Map<String, dynamic>?;
    final hours = stored?['h'] as Map<String, dynamic>?;

    return List<HourStat?>.generate(24, (hour) {
      final h = hours?['$hour'] as Map<String, dynamic>?;
      final n = h == null ? 0 : _i(h['n']);
      if (h != null && n > 0) {
        final sn = _i(h['sn']);
        return HourStat(
          hour: hour,
          score: sn > 0 ? _d(h['sc']) / sn : null,
          hr: _d(h['hr']) / n,
          hrv: _d(h['hrv']) / n,
          temp: _d(h['temp']) / n,
          steps: _i(h['st']),
          simulated: false,
        );
      }
      final future = isFutureDay || (isToday && hour > now.hour);
      if (!demo || future) return null;
      return _simulate(d0, hour);
    });
  }

  DayStat dayStat(DateTime day, {required bool demo}) {
    final d0 = dateOnly(day);
    final list = hourly(d0, demo: demo).whereType<HourStat>().toList();
    if (list.isEmpty) return DayStat(date: d0, hasData: false);

    double avg(Iterable<double> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
    final scores = list.map((e) => e.score).whereType<double>();

    final stored = _all[dayKey(d0)] as Map<String, dynamic>?;
    final realTotal = stored == null ? 0 : _i(stored['steps']);
    final sumSteps = list.fold<int>(0, (s, e) => s + e.steps);

    return DayStat(
      date: d0,
      hasData: true,
      score: scores.isEmpty ? null : avg(scores),
      hr: avg(list.map((e) => e.hr)),
      hrv: avg(list.map((e) => e.hrv)),
      temp: avg(list.map((e) => e.temp)),
      steps: realTotal > 0 ? realTotal : sumSteps,
      sleep: _sleep(d0),
      simulated: list.any((e) => e.simulated),
    );
  }

  /// [end] dahil, geriye doğru [count] günlük özet (eskiden yeniye sıralı).
  List<DayStat> days(DateTime end, int count, {required bool demo}) {
    final e = dateOnly(end);
    return List<DayStat>.generate(
      count,
      (i) => dayStat(addDays(e, -(count - 1 - i)), demo: demo),
    );
  }

  // ---------------------------------------------------------------
  // Örnek (simülasyon) veri: aynı gün/saat her zaman aynı değeri üretir.
  // ---------------------------------------------------------------
  HourStat _simulate(DateTime day, int hour) {
    final dayRng = Random(day.year * 10000 + day.month * 100 + day.day);
    final base = 60 + dayRng.nextInt(26).toDouble();
    final rng = Random(day.year * 1000000 + day.month * 10000 + day.day * 100 + hour);

    final warmDip = 14 * exp(-pow(hour - 14, 2) / 8);
    final coolDip = 10 * exp(-pow(hour - 6, 2) / 6);
    final score = (base - warmDip - coolDip + rng.nextDouble() * 6 - 3).clamp(25.0, 98.0).toDouble();

    final active = hour >= 7 && hour <= 21;
    final peak = (hour == 8 || hour == 13 || hour == 18) ? 2 : 1;
    final steps = active ? (150 + rng.nextInt(550)) * peak : rng.nextInt(20);

    final hr = (hour < 6 ? 58.0 : 66.0) + steps / 60 + rng.nextDouble() * 6;
    final hrv = (62 - (hr - 60) * 0.6 + rng.nextDouble() * 6 - 3).clamp(20.0, 80.0).toDouble();
    final temp = 36.5 + 0.3 * sin(pi * (hour - 10) / 12) + rng.nextDouble() * 0.1;

    return HourStat(
      hour: hour,
      score: score,
      hr: hr,
      hrv: hrv,
      temp: temp,
      steps: steps,
      simulated: true,
    );
  }

  double _sleep(DateTime day) {
    final rng = Random(day.year * 10000 + day.month * 100 + day.day + 7);
    return double.parse((5.8 + rng.nextDouble() * 2.4).toStringAsFixed(1));
  }
}
