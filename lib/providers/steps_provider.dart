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

  const StepsState({required this.steps, required this.status});

  StepsState copyWith({int? steps, StepsStatus? status}) =>
      StepsState(steps: steps ?? this.steps, status: status ?? this.status);
}

/// Telefonun adım sayar sensöründen BUGÜNKÜ adımı hesaplar.
/// Sensör, telefon açıldığından beri toplam adımı verir; biz gün içindeki
/// farkı biriktirip SharedPreferences'ta saklarız (uygulama kapalıyken atılan
/// adımlar da bir sonraki açılışta eklenir).
class StepsNotifier extends StateNotifier<StepsState> {
  StepsNotifier(this._prefs)
      : super(const StepsState(steps: 0, status: StepsStatus.starting)) {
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
    await start();
  }

  /// İzin ister ve sensörü dinlemeye başlar.
  Future<void> start() async {
    final status = await _permission.request();
    if (!mounted) return;
    if (!status.isGranted) {
      state = state.copyWith(status: StepsStatus.permissionDenied);
      return;
    }
    await _sub?.cancel();
    _sub = Pedometer.stepCountStream.listen(
      _onStep,
      onError: (Object _) {
        if (mounted) state = state.copyWith(status: StepsStatus.unavailable);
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

    if (mounted) state = StepsState(steps: steps, status: StepsStatus.active);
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