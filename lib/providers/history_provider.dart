import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/history_models.dart';
import '../models/weather_model.dart';
import '../services/comfort_service.dart';
import '../services/history_store.dart';
import '../utils/tr_date.dart';
import 'feedback_provider.dart';
import 'health_provider.dart';
import 'location_provider.dart';
import 'settings_provider.dart';
import 'steps_provider.dart';
import 'thermal_ml_provider.dart';
import 'weather_provider.dart';

export '../models/history_models.dart' show Period, PeriodDays, PeriodSel, PeriodSelX;

class PeriodNotifier extends StateNotifier<PeriodSel> {
  PeriodNotifier(Period initial)
      : super(PeriodSel(period: initial, anchor: dateOnly(DateTime.now())));

  void setPeriod(Period p) => state = PeriodSel(period: p, anchor: state.anchor);

  void setAnchor(DateTime d) {
    final today = dateOnly(DateTime.now());
    final a = dateOnly(d);
    state = PeriodSel(period: state.period, anchor: a.isAfter(today) ? today : a);
  }

  /// dir: -1 önceki dönem, +1 sonraki dönem
  void shift(int dir) {
    final today = dateOnly(DateTime.now());
    var a = addDays(state.anchor, dir * state.period.days);
    if (a.isAfter(today)) a = today;
    state = PeriodSel(period: state.period, anchor: a);
  }
}

final healthPeriodProvider =
    StateNotifierProvider<PeriodNotifier, PeriodSel>((ref) => PeriodNotifier(Period.day));
final historyPeriodProvider =
    StateNotifierProvider<PeriodNotifier, PeriodSel>((ref) => PeriodNotifier(Period.week));

final historyStoreProvider = Provider<HistoryStore>(
  (ref) => HistoryStore(ref.watch(sharedPreferencesProvider)),
);

/// Yeni gerçek örnek eklenince artar; ekranlar bunu izleyip yenilenir.
final historyVersionProvider = StateProvider<int>((ref) => 0);

/// Akıllı saat bağlıyken canlı ölçümleri kaydeder ve Health Connect'teki
/// geçmiş saatlik/günlük verileri yerel geçmişe senkronize eder.
class HistoryRecorder {
  HistoryRecorder(this._ref) {
    _first = Timer(const Duration(seconds: 3), () async {
      await syncFromHealthConnect();
      _sample();
    });
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _sample());
  }

  final Ref _ref;
  Timer? _first;
  late final Timer _timer;
  bool _isSyncingHistory = false;

  /// Health Connect üzerindeki son 30 günün günlük ve bugünün saatlik nabız/uyku/adım
  /// geçmişini HistoryStore veritabanına aktarır.
  Future<void> syncFromHealthConnect({DateTime? specificDay}) async {
    if (_isSyncingHistory) return;
    // KVKK: açık rıza yoksa sağlık geçmişi saklanmaz.
    if (!_ref.read(consentProvider)) return;
    final bio = _ref.read(biometricsProvider);
    if (!bio.connected) return;

    _isSyncingHistory = true;
    try {
      final source = _ref.read(watchSourceProvider);
      final store = _ref.read(historyStoreProvider);
      final personalOffset = _ref.read(personalOffsetProvider);
      final targetDay = dateOnly(specificDay ?? DateTime.now());

      // Geçmiş saatlerin skoru o saatin gerçek havasıyla hesaplanır (bugünün havasıyla değil).
      var pastWeather = <DateTime, WeatherModel>{};
      try {
        final pos = await _ref.read(positionProvider.future);
        pastWeather = await _ref.read(weatherServiceProvider).fetchPastHourly(
              latitude: pos.latitude,
              longitude: pos.longitude,
            );
      } catch (_) {
        // Konum/hava alınamazsa skorlar boş kalır, ölçümler yine aktarılır.
      }

      // 1) Seçili günün (varsayılan bugün) 24 saatlik verisini aktar
      final dayHist = await source.fetchPeriodHistory(
        rangeStart: targetDay,
        count: 24,
        isDay: true,
      );

      final dayScores = List<double>.filled(24, 0);
      for (var h = 0; h < 24; h++) {
        final hr = dayHist.hrBuckets[h].round();
        final w = pastWeather[DateTime(targetDay.year, targetDay.month, targetDay.day, h)];
        if (hr > 0 && w != null) {
          dayScores[h] = ComfortService.evaluate(
            w,
            heartRate: hr,
            personalOffset: personalOffset,
          ).score.toDouble();
        }
      }

      await store.mergeHealthConnectDay(
        dayDate: targetDay,
        hrBuckets: dayHist.hrBuckets,
        hrvBuckets: dayHist.hrvBuckets,
        tempBuckets: dayHist.tempBuckets,
        stepBuckets: dayHist.stepBuckets,
        scoreBuckets: dayScores,
        totalSteps: dayHist.totalSteps,
        totalCalories: dayHist.totalCalories,
        totalActiveMinutes: dayHist.totalActiveMinutes,
        sleepHours: dayHist.avgSleepHours,
      );

      // 2) Son 30 günün özet verilerini aktar
      final today = dateOnly(DateTime.now());
      final start30 = addDays(today, -29);
      final monthHist = await source.fetchPeriodHistory(
        rangeStart: start30,
        count: 30,
        isDay: false,
      );

      // Günlük skor: o günün 08:00–20:00 saatlerindeki gerçek havasıyla hesaplanan
      // skorların ortalaması (günlük ortalama nabız ve o günün uykusu ile).
      final monthScores = List<double>.filled(30, 0);
      for (var i = 0; i < 30; i++) {
        final hr = monthHist.hrBuckets[i].round();
        if (hr <= 0) continue;
        final d = addDays(start30, i);
        var sum = 0.0;
        var n = 0;
        for (var h = 8; h <= 20; h++) {
          final w = pastWeather[DateTime(d.year, d.month, d.day, h)];
          if (w == null) continue;
          sum += ComfortService.evaluate(
            w,
            heartRate: hr,
            personalOffset: personalOffset,
            sleepHours: monthHist.sleepBuckets[i],
          ).score.toDouble();
          n++;
        }
        if (n > 0) monthScores[i] = sum / n;
      }

      await store.mergeHealthConnectDays(
        rangeStart: start30,
        hrBuckets: monthHist.hrBuckets,
        hrvBuckets: monthHist.hrvBuckets,
        tempBuckets: monthHist.tempBuckets,
        stepBuckets: monthHist.stepBuckets,
        calorieBuckets: monthHist.calorieBuckets,
        activeMinuteBuckets: monthHist.activeMinuteBuckets,
        sleepBuckets: monthHist.sleepBuckets,
        scoreBuckets: monthScores,
      );

      _ref.read(historyVersionProvider.notifier).state++;
    } finally {
      _isSyncingHistory = false;
    }
  }

  void _sample() {
    // KVKK: açık rıza yoksa sağlık geçmişi saklanmaz.
    if (!_ref.read(consentProvider)) return;
    final bio = _ref.read(biometricsProvider);
    // Saat bağlı değilse adım telefonun adım sayarından alınır; nabız/HRV/uyku 0 kalır.
    final steps = bio.connected ? bio.steps : _ref.read(stepsProvider).steps;
    final evalHr = (bio.connected && bio.heartRate > 0) ? bio.heartRate : 72;

    final weather = _ref.read(weatherProvider).valueOrNull;
    double? score;
    if (weather != null) {
      final mlAdj = _ref.read(thermalMlProvider).predictAdjustment(
            temperatureC: weather.temperature,
            humidity: weather.humidity,
            windSpeedMs: weather.windSpeed,
            heartRate: evalHr,
            dailySteps: steps,
          );
      score = ComfortService.evaluate(
        weather,
        heartRate: evalHr,
        personalOffset: _ref.read(personalOffsetProvider),
        mlAdjustment: mlAdj,
        hrv: bio.connected ? bio.hrv : 0,
        sleepHours: bio.connected ? bio.sleepHours : 0.0,
      ).score.toDouble();
    }

    _ref.read(historyStoreProvider).addSample(
          DateTime.now(),
          hr: bio.connected ? bio.heartRate : 0,
          hrv: bio.connected ? bio.hrv : 0,
          temp: bio.connected ? bio.bodyTemp : 0.0,
          stepsTotal: steps,
          caloriesTotal: bio.activeCalories,
          activeMinutesTotal: bio.activeMinutes,
          sleepHours: bio.sleepHours,
          score: score,
        );
    _ref.read(historyVersionProvider.notifier).state++;
  }

  void dispose() {
    _first?.cancel();
    _timer.cancel();
  }
}

final historyRecorderProvider = Provider<HistoryRecorder>((ref) {
  final recorder = HistoryRecorder(ref);
  ref.listen<bool>(
    biometricsProvider.select((b) => b.connected),
    (prev, next) {
      if (next && prev != true) {
        recorder.syncFromHealthConnect();
      }
    },
  );
  ref.onDispose(recorder.dispose);
  return recorder;
});