import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/health.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'health_provider.dart';
import 'settings_provider.dart';

enum StepsStatus { starting, active, permissionDenied, unavailable }

class StepsState {
  final int steps;
  final StepsStatus status;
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

/// Telefonun adım sayar sensöründen BUGÜNKÜ adımı hesaplar; Health Connect'teki
/// tekilleştirilmiş saat adımlarıyla senkronize eder.
class StepsNotifier extends StateNotifier<StepsState> with WidgetsBindingObserver {
  StepsNotifier(this._prefs, this._watchSource)
      : super(const StepsState(steps: 0, status: StepsStatus.starting)) {
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  final SharedPreferences _prefs;
  final HealthConnectWatchSource _watchSource;
  final Health _health = Health();
  StreamSubscription<StepCount>? _sub;
  Timer? _hcTimer;

  static const _kDay = 'steps_day';
  static const _kToday = 'steps_today';
  static const _kPhoneToday = 'steps_phone_today';
  static const _kLastCounter = 'steps_last_counter';

  Permission get _permission =>
      Platform.isIOS ? Permission.sensors : Permission.activityRecognition;

  String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _resetIfNewDay();
      syncWithHealthConnect();
    }
  }

  Future<void> _resetIfNewDay() async {
    final todayKey = _dayKey(DateTime.now());
    if (_prefs.getString(_kDay) != todayKey) {
      await _prefs.setString(_kDay, todayKey);
      await _prefs.setInt(_kPhoneToday, 0);
      await _prefs.setInt(_kToday, 0);
      if (mounted) {
        state = state.copyWith(steps: 0);
      }
    }
  }

  Future<void> _init() async {
    await _resetIfNewDay();
    state = state.copyWith(steps: _prefs.getInt(_kToday) ?? 0);

    final granted = (await _permission.status).isGranted;
    if (!mounted) return;
    if (granted) {
      await _listen();
    } else {
      state = state.copyWith(status: StepsStatus.permissionDenied);
    }

    await syncWithHealthConnect();
    _hcTimer?.cancel();
    _hcTimer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => syncWithHealthConnect(),
    );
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
          state = state.copyWith(
            status: StepsStatus.unavailable,
            error: e.toString(),
          );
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

  /// Bugün Health Connect'te biriken tekilleştirilmiş saat adımlarını senkronize eder.
  Future<void> syncWithHealthConnect() async {
    try {
      await _resetIfNewDay();
      await _health.configure();
      final types = [HealthDataType.STEPS];
      final hasPerm = await _health.hasPermissions(types) ?? false;
      if (!hasPerm || !mounted) return;

      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final totalFromHc =
          await _watchSource.fetchDeduplicatedSteps(startOfDay, now);
      if (!mounted) return;

      final phoneSteps = _prefs.getInt(_kPhoneToday) ?? 0;
      final effective = math.max(phoneSteps, totalFromHc);

      await _prefs.setInt(_kToday, effective);
      state = state.copyWith(
        steps: effective,
        status: effective > 0 ? StepsStatus.active : state.status,
        clearError: true,
      );
    } catch (_) {
      // Health Connect erişilemezse mevcut telefon pedometresi akışı devam eder.
    }
  }

  void _onStep(StepCount event) {
    final counter = event.steps;
    final today = _dayKey(DateTime.now());
    final savedDay = _prefs.getString(_kDay);
    final last = _prefs.getInt(_kLastCounter);
    var phoneSteps = _prefs.getInt(_kPhoneToday) ?? 0;
    var steps = _prefs.getInt(_kToday) ?? 0;

    if (savedDay != today) {
      phoneSteps = 0;
      steps = 0;
    } else if (last != null) {
      final delta = counter >= last ? counter - last : counter;
      phoneSteps += delta;
    }

    steps = math.max(phoneSteps, steps);

    _prefs.setString(_kDay, today);
    _prefs.setInt(_kPhoneToday, phoneSteps);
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
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _hcTimer?.cancel();
    super.dispose();
  }
}

final stepsProvider = StateNotifierProvider<StepsNotifier, StepsState>(
  (ref) => StepsNotifier(
    ref.watch(sharedPreferencesProvider),
    ref.watch(watchSourceProvider),
  ),
);