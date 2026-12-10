import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/history_models.dart';
import '../services/comfort_service.dart';
import '../services/history_store.dart';
import '../utils/tr_date.dart';
import 'feedback_provider.dart';
import 'health_provider.dart';
import 'settings_provider.dart';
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

/// Her ~30 sn'de bir akıllı saat bağlıysa gerçek nabız, stres, adım, kalori,
/// uyku ve konfor skorunu geçmişe kaydeder.
class HistoryRecorder {
  HistoryRecorder(this._ref) {
    _first = Timer(const Duration(seconds: 6), _sample);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _sample());
  }

  final Ref _ref;
  Timer? _first;
  late final Timer _timer;

  void _sample() {
    if (!_ref.read(consentProvider)) return;

    final bio = _ref.read(biometricsProvider);
    if (!bio.connected) return;

    final weather = _ref.read(weatherProvider).valueOrNull;
    double? score;
    if (weather != null && bio.heartRate > 0) {
      final mlAdj = _ref.read(thermalMlProvider).predictAdjustment(
            temperatureC: weather.temperature,
            humidity: weather.humidity,
            windSpeedMs: weather.windSpeed,
            heartRate: bio.heartRate,
            dailySteps: bio.steps,
          );
      score = ComfortService.evaluate(
        weather,
        heartRate: bio.heartRate,
        personalOffset: _ref.read(personalOffsetProvider),
        mlAdjustment: mlAdj,
      ).score.toDouble();
    }

    _ref.read(historyStoreProvider).addSample(
          DateTime.now(),
          hr: bio.heartRate,
          stress: bio.stress,
          hrv: bio.hrv,
          temp: bio.bodyTemp,
          stepsTotal: bio.steps,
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
  ref.onDispose(recorder.dispose);
  return recorder;
});