import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/history_models.dart';
import '../utils/tr_date.dart';

/// Konfor ve sağlık geçmişini cihazda saklar (120 gün).
/// Gerçek ölçümleri (saat bağlıysa saat verileri, değilse telefon adım sayarı ve
/// o anki hava ile hesaplanan konfor skoru) kaydeder;
/// hiçbir koşulda sahte veya simülasyon veri üretmez.
class HistoryStore {
  HistoryStore(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;
  static const String _key = 'history_v2';
  Map<String, dynamic> _all = {};

  static int _i(dynamic v) => (v as num?)?.toInt() ?? 0;
  static double _d(dynamic v) => (v as num?)?.toDouble() ?? 0;

  void _load() {
    if (_prefs.containsKey('history_v1')) {
      _prefs.remove('history_v1');
    }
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

  Map<String, dynamic> exportAll() => _all;

  bool get isEmpty => _all.isEmpty;

  void addSample(
    DateTime t, {
    required int hr,
    int hrv = 0,
    required double temp,
    required int stepsTotal,
    double caloriesTotal = 0,
    int activeMinutesTotal = 0,
    double sleepHours = 0,
    double? score,
    String? voteLabel,
  }) {
    if (hr <= 0 &&
        stepsTotal <= 0 &&
        caloriesTotal <= 0 &&
        sleepHours <= 0 &&
        score == null &&
        voteLabel == null) {
      return;
    }

    final day = (_all[dayKey(t)] ??= <String, dynamic>{}) as Map<String, dynamic>;
    final hours = (day['h'] ??= <String, dynamic>{}) as Map<String, dynamic>;
    final h = (hours['${t.hour}'] ??= <String, dynamic>{}) as Map<String, dynamic>;

    if (hr > 0) {
      h['n'] = _i(h['n']) + 1;
      h['hr'] = _d(h['hr']) + hr;
      if (hrv > 0) {
        h['hrvn'] = _i(h['hrvn']) + 1;
        h['hrv'] = _d(h['hrv']) + hrv;
      }
      h['temp'] = _d(h['temp']) + temp;
    }

    if (score != null) {
      h['sn'] = _i(h['sn']) + 1;
      h['sc'] = _d(h['sc']) + score;
    }
    if (voteLabel != null) {
      h['vl'] = voteLabel;
    }

    final prevSteps = day['last'] as int?;
    final deltaSteps =
        prevSteps == null ? 0 : (stepsTotal >= prevSteps ? stepsTotal - prevSteps : stepsTotal);
    day['last'] = stepsTotal;
    if (stepsTotal > 0) {
      day['steps'] = stepsTotal;
    }
    h['st'] = _i(h['st']) + deltaSteps;

    if (caloriesTotal > 0) {
      day['cal'] = caloriesTotal;
    }
    if (activeMinutesTotal > 0) {
      day['act'] = activeMinutesTotal;
    }
    if (sleepHours > 0) {
      day['slp'] = sleepHours;
    }

    _save();
  }

  /// Health Connect'ten çekilen 24 saatlik verileri ilgili günün boş/eksik saat kovalarına yazar.
  Future<void> mergeHealthConnectDay({
    required DateTime dayDate,
    required List<double> hrBuckets,
    required List<double> hrvBuckets,
    required List<double> tempBuckets,
    required List<double> stepBuckets,
    required List<double> scoreBuckets,
    required int totalSteps,
    required double totalCalories,
    required int totalActiveMinutes,
    required double sleepHours,
  }) async {
    final d0 = dateOnly(dayDate);
    final hasAny = hrBuckets.any((v) => v > 0) ||
        stepBuckets.any((v) => v > 0) ||
        totalSteps > 0 ||
        totalCalories > 0 ||
        sleepHours > 0;
    if (!hasAny) return;

    final day = (_all[dayKey(d0)] ??= <String, dynamic>{}) as Map<String, dynamic>;
    final hours = (day['h'] ??= <String, dynamic>{}) as Map<String, dynamic>;

    for (var i = 0; i < 24; i++) {
      final hr = i < hrBuckets.length ? hrBuckets[i] : 0.0;
      final hrv = i < hrvBuckets.length ? hrvBuckets[i] : 0.0;
      final temp = i < tempBuckets.length ? tempBuckets[i] : 0.0;
      final st = i < stepBuckets.length ? stepBuckets[i].round() : 0;
      final sc = i < scoreBuckets.length ? scoreBuckets[i] : 0.0;

      if (hr <= 0 && st <= 0 && sc <= 0) continue;

      final h = (hours['$i'] ??= <String, dynamic>{}) as Map<String, dynamic>;
      if (hr > 0) {
        h['n'] = 1;
        h['hr'] = hr;
        if (hrv > 0) {
          h['hrvn'] = 1;
          h['hrv'] = hrv;
        }
        if (temp > 0) {
          h['temp'] = temp;
        }
      }
      if (st > 0 && st > _i(h['st'])) {
        h['st'] = st;
      }
      if (sc > 0 && _i(h['sn']) == 0) {
        h['sn'] = 1;
        h['sc'] = sc;
      }
    }

    if (totalSteps > _i(day['steps'])) day['steps'] = totalSteps;
    if (totalCalories > _d(day['cal'])) day['cal'] = totalCalories;
    if (totalActiveMinutes > _i(day['act'])) day['act'] = totalActiveMinutes;
    if (sleepHours > 0) day['slp'] = sleepHours;

    await _save();
  }

  /// Health Connect'ten çekilen çok günlük geçmiş verileri (7/30 gün) yerel geçmişe aktarır.
  Future<void> mergeHealthConnectDays({
    required DateTime rangeStart,
    required List<double> hrBuckets,
    required List<double> hrvBuckets,
    required List<double> tempBuckets,
    required List<double> stepBuckets,
    required List<double> calorieBuckets,
    required List<double> activeMinuteBuckets,
    required List<double> sleepBuckets,
    required List<double> scoreBuckets,
  }) async {
    final start = dateOnly(rangeStart);
    bool changed = false;

    for (var i = 0; i < hrBuckets.length; i++) {
      final d0 = addDays(start, i);
      final hr = hrBuckets[i];
      final hrv = i < hrvBuckets.length ? hrvBuckets[i] : 0.0;
      final temp = i < tempBuckets.length ? tempBuckets[i] : 0.0;
      final st = i < stepBuckets.length ? stepBuckets[i].round() : 0;
      final cal = i < calorieBuckets.length ? calorieBuckets[i] : 0.0;
      final act = i < activeMinuteBuckets.length ? activeMinuteBuckets[i].round() : 0;
      final slp = i < sleepBuckets.length ? sleepBuckets[i] : 0.0;
      final sc = i < scoreBuckets.length ? scoreBuckets[i] : 0.0;

      if (hr <= 0 && st <= 0 && cal <= 0 && slp <= 0) continue;

      changed = true;
      final day = (_all[dayKey(d0)] ??= <String, dynamic>{}) as Map<String, dynamic>;
      final hours = (day['h'] ??= <String, dynamic>{}) as Map<String, dynamic>;

      if (st > _i(day['steps'])) day['steps'] = st;
      if (cal > _d(day['cal'])) day['cal'] = cal;
      if (act > _i(day['act'])) day['act'] = act;
      if (slp > 0) day['slp'] = slp;

      // Günlük ortalama veriyi öğle (12:00) kovasına özet olarak işle (saatlik veri yoksa)
      final hasHourlyHr = hours.values.any((v) => v is Map && _i(v['n']) > 0);
      if (!hasHourlyHr && (hr > 0 || sc > 0)) {
        final h = (hours['12'] ??= <String, dynamic>{}) as Map<String, dynamic>;
        if (hr > 0) {
          h['n'] = 1;
          h['hr'] = hr;
          if (hrv > 0) {
            h['hrvn'] = 1;
            h['hrv'] = hrv;
          }
          if (temp > 0) h['temp'] = temp;
        }
        if (sc > 0 && _i(h['sn']) == 0) {
          h['sn'] = 1;
          h['sc'] = sc;
        }
      }
    }

    if (changed) {
      await _save();
    }
  }

  List<HourStat?> hourly(DateTime day, {bool demo = false}) {
    final d0 = dateOnly(day);
    final stored = _all[dayKey(d0)] as Map<String, dynamic>?;
    final hours = stored?['h'] as Map<String, dynamic>?;

    return List<HourStat?>.generate(24, (hour) {
      final h = hours?['$hour'] as Map<String, dynamic>?;
      if (h == null) return null;

      final n = _i(h['n']);
      final hrvN = _i(h['hrvn']);
      final sn = _i(h['sn']);
      final st = _i(h['st']);
      if (n == 0 && sn == 0 && st == 0) return null;

      return HourStat(
        hour: hour,
        score: sn > 0 ? _d(h['sc']) / sn : null,
        hr: n > 0 ? _d(h['hr']) / n : 0,
        hrv: hrvN > 0 ? _d(h['hrv']) / hrvN : 0,
        temp: n > 0 ? _d(h['temp']) / n : 0,
        steps: st,
        calories: _d(h['cal']),
        activeMinutes: _i(h['act']),
        simulated: false,
        voteLabel: h['vl'] as String?,
      );
    });
  }

  DayStat dayStat(DateTime day, {bool demo = false}) {
    final d0 = dateOnly(day);
    final list = hourly(d0).whereType<HourStat>().toList();
    final stored = _all[dayKey(d0)] as Map<String, dynamic>?;

    final realSteps = stored == null ? 0 : _i(stored['steps']);
    final realCal = stored == null ? 0.0 : _d(stored['cal']);
    final realAct = stored == null ? 0 : _i(stored['act']);
    final realSleep = stored == null ? 0.0 : _d(stored['slp']);

    if (list.isEmpty && realSteps == 0 && realCal == 0 && realSleep == 0) {
      return DayStat(date: d0, hasData: false);
    }

    double avg(Iterable<double> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
    final scores = list.map((e) => e.score).whereType<double>();
    final hrList = list.map((e) => e.hr).where((v) => v > 0);
    final hrvList = list.map((e) => e.hrv).where((v) => v > 0);
    final tempList = list.map((e) => e.temp).where((v) => v > 0);
    final sumSteps = list.fold<int>(0, (s, e) => s + e.steps);

    return DayStat(
      date: d0,
      hasData: true,
      score: scores.isEmpty ? null : avg(scores),
      hr: avg(hrList),
      hrv: avg(hrvList),
      temp: avg(tempList),
      steps: realSteps > 0 ? realSteps : sumSteps,
      calories: realCal,
      activeMinutes: realAct,
      sleep: realSleep,
      simulated: false,
      feedbackCount: list.where((e) => e.voteLabel != null).length,
    );
  }

  List<DayStat> days(DateTime end, int count, {bool demo = false}) {
    final e = dateOnly(end);
    return List<DayStat>.generate(
      count,
      (i) => dayStat(addDays(e, -(count - 1 - i))),
    );
  }
}