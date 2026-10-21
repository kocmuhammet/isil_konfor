import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/comfort_service.dart';
import '../services/history_store.dart';
import '../utils/tr_date.dart';
import 'feedback_provider.dart';
import 'health_provider.dart';
import 'settings_provider.dart';
import 'steps_provider.dart';
import 'weather_provider.dart';

enum Period { day, week, month }

extension PeriodX on Period {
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
}

/// Seçili dönem: [anchor] günü dönemin SON günüdür (Hafta = anchor dahil son 7 gün).
class PeriodSel {
  final Period period;
  final DateTime anchor;
  const PeriodSel(this.period, this.anchor);

  DateTime get start => addDays(anchor, -(period.days - 1));
  bool get isCurrent => !anchor.isBefore(dateOnly(DateTime.now()));
}

class PeriodNotifier extends StateNotifier<PeriodSel> {
  PeriodNotifier(Period initial) : super(PeriodSel(initial, dateOnly(DateTime.now())));

  void setPeriod(Period p) => state = PeriodSel(p, state.anchor);

  void setAnchor(DateTime d) {
    final today = dateOnly(DateTime.now());
    final a = dateOnly(d);
    state = PeriodSel(state.period, a.isAfter(today) ? today : a);
  }

  /// dir: -1 önceki dönem, +1 sonraki dönem
  void shift(int dir) {
    final today = dateOnly(DateTime.now());
    var a = addDays(state.anchor, dir * state.period.days);
    if (a.isAfter(today)) a = today;
    state = PeriodSel(state.period, a);
  }
}

final healthPeriodProvider =
    StateNotifierProvider<PeriodNotifier, PeriodSel>((ref) => PeriodNotifier(Period.day));
final historyPeriodProvider =
    StateNotifierProvider<PeriodNotifier, PeriodSel>((ref) => PeriodNotifier(Period.week));

final historyStoreProvider =
    Provider<HistoryStore>((ref) => HistoryStore(ref.watch(sharedPreferencesProvider)));

/// Yeni örnek eklenince artar; ekranlar bunu izleyip yenilenir.
final historyVersionProvider = StateProvider<int>((ref) => 0);

/// Her ~30 sn'de bir nabız, adım ve konfor skorunu geçmişe kaydeder.
/// Yalnızca KVKK açık rızası verildiyse kayıt yapar.
class HistoryRecorder {
  HistoryRecorder(this._ref) {
    _first = Timer(const Duration(seconds: 8), _sample);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _sample());
  }

  final Ref _ref;
  Timer? _first;
  late final Timer _timer;

  void _sample() {
    if (!_ref.read(consentProvider)) return;

    final bio = _ref.read(biometricsProvider);
    final steps = _ref.read(stepsProvider).steps;
    final weather = _ref.read(weatherProvider).valueOrNull;

    double? score;
    if (weather != null) {
      score = ComfortService.evaluate(
        weather,
        heartRate: bio.heartRate,
        personalOffset: _ref.read(personalOffsetProvider),
      ).score.toDouble();
    }

    _ref.read(historyStoreProvider).addSample(
          DateTime.now(),
          hr: bio.heartRate,
          hrv: bio.hrv,
          temp: bio.bodyTemp,
          stepsTotal: steps,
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
