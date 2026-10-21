import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'settings_provider.dart';

enum StepsStatus { starting, active, permissionDenied, unavailable }

class StepsState {
  final int steps;
  final StepsStatus status;
  // Tanılama alanları (Uygulama Ayarları > Adım sayar tanılama)
  final int? rawCounter;
  final int eventCount;
  final DateTime? lastEvent;
  final String? error;

  const StepsState({
    required this.steps,
    required this.status,
    this.rawCounter,
    this.eventCount = 0,
    this.lastEvent,
    this.error,
  });

  StepsState copyWith({
    int? steps,
    StepsStatus? status,
    int? rawCounter,
    int? eventCount,
    DateTime? lastEvent,
    String? error,
    bool clearError = false,
  }) =>
      StepsState(
        steps: steps ?? this.steps,
        status: status ?? this.status,
        rawCounter: rawCounter ?? this.rawCounter,
        eventCount: eventCount ?? this.eventCount,
        lastEvent: lastEvent ?? this.lastEvent,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Telefonun adım sayar sensöründen BUGÜNKÜ adımı hesaplar.
/// Sensör, telefon açıldığından beri toplam adımı verir; biz gün içindeki
/// farkı biriktirip saklarız (uygulama kapalıyken atılan adımlar da sonraki
/// açılışta eklenir). Sayım ilk sensör olayından itibaren başlar.
///
/// İzin burada kendiliğinden İSTENMEZ; ilk açılış akışı / "izin ver" düğmesi
/// [start] ile ister (aynı anda birden fazla izin penceresi çakışmasın diye).
class StepsNotifier extends StateNotifier<StepsState> {
  StepsNotifier(this._prefs) : super(const StepsState(steps: 0, status: StepsStatus.starting)) {
    _init();
  }

  final SharedPreferences _prefs;
  StreamSubscription<StepCount>? _sub;

  static const _kDay = 'steps_day';
  static const _kToday = 'steps_today';
  static const _kLastCounter = 'steps_last_counter';

  Permission get _permission =>
      Platform.isIOS ? Permission.sensors : Permission.activityRecognition;

  String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _init() async {
    if (_prefs.getString(_kDay) == _dayKey(DateTime.now())) {
      state = state.copyWith(steps: _prefs.getInt(_kToday) ?? 0);
    }
    final granted = (await _permission.status).isGranted;
    if (!mounted) return;
    if (granted) {
      await _listen();
    } else {
      state = state.copyWith(status: StepsStatus.permissionDenied);
    }
  }

  /// İzin ister ve sensörü dinlemeye başlar.
  Future<void> start() async {
    final status = await _permission.request();
    if (!mounted) return;
    if (!status.isGranted) {
      state = state.copyWith(status: StepsStatus.permissionDenied);
      return;
    }
    await _listen();
  }

  Future<void> _listen() async {
    await _sub?.cancel();
    if (!mounted) return;
    state = state.copyWith(status: StepsStatus.starting, clearError: true);
    _sub = Pedometer.stepCountStream.listen(
      _onStep,
      onError: (Object e) {
        if (mounted) {
          state = state.copyWith(status: StepsStatus.unavailable, error: e.toString());
        }
      },
    );
  }

  /// İzin kalıcı reddedildiyse ayarları açar, değilse tekrar ister.
  Future<void> requestAgain() async {
    if (await _permission.isPermanentlyDenied) {
      await openAppSettings();
      return;
    }
    await start();
  }

  void _onStep(StepCount event) {
    final counter = event.steps;
    final today = _dayKey(DateTime.now());
    final savedDay = _prefs.getString(_kDay);
    final last = _prefs.getInt(_kLastCounter);
    var steps = _prefs.getInt(_kToday) ?? 0;

    if (savedDay != today) {
      steps = 0; // yeni gün
    } else if (last != null) {
      // Telefon yeniden başladıysa sayaç sıfırdan başlar (counter < last).
      steps += counter >= last ? counter - last : counter;
    }

    _prefs.setString(_kDay, today);
    _prefs.setInt(_kToday, steps);
    _prefs.setInt(_kLastCounter, counter);

    if (mounted) {
      state = state.copyWith(
        steps: steps,
        status: StepsStatus.active,
        rawCounter: counter,
        eventCount: state.eventCount + 1,
        lastEvent: DateTime.now(),
        clearError: true,
      );
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final stepsProvider = StateNotifierProvider<StepsNotifier, StepsState>(
  (ref) => StepsNotifier(ref.watch(sharedPreferencesProvider)),
);
