import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/health.dart';

import '../models/biometrics_model.dart';
import 'steps_provider.dart';

/// Biyometrik veri kaynağı arayüzü.
abstract class BiometricSource {
  Future<Biometrics?> fetchLatest({required double activity});
  Biometrics fallbackNext({required double activity});
}

/// Saat bağlı değilken veya Health Connect'te güncel ölçüm yokken çalışan kaynak.
class SimulatedWatchSource implements BiometricSource {
  final Random _rng = Random();
  int _hr = 72;
  int _hrv = 58;

  @override
  Future<Biometrics?> fetchLatest({required double activity}) async => null;

  @override
  Biometrics fallbackNext({required double activity}) {
    final targetHr = (70 + activity * 55).round().clamp(62, 165);
    _hr = (_hr + (targetHr - _hr) * 0.35 + (_rng.nextInt(5) - 2)).round().clamp(58, 175);
    _hrv = (64 - activity * 22 + (_rng.nextInt(9) - 4)).round().clamp(20, 110);
    final estimatedTemp = double.parse((36.4 + activity * 0.55 + (_rng.nextDouble() * 0.12 - 0.06)).toStringAsFixed(1));

    return Biometrics(
      heartRate: _hr,
      bodyTemp: estimatedTemp,
      hrv: _hrv,
      simulated: true,
      updatedAt: DateTime.now(),
      sourceLabel: 'Simülasyon / Telefon Modu',
    );
  }
}

/// Google Health Connect üzerinden Redmi Watch 5 Lite verilerini okuyan kaynak.
class HealthConnectWatchSource implements BiometricSource {
  HealthConnectWatchSource(this._fallback);

  final BiometricSource _fallback;
  final Health _health = Health();
  bool _configured = false;

  static const List<HealthDataType> _types = [
    HealthDataType.HEART_RATE,
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
  ];

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  /// İzinlerin verilip verilmediğini kontrol eder; gerekirse izin penceresini açar.
  Future<bool> requestPermissions() async {
    await _ensureConfigured();
    final hasPerm = await _health.hasPermissions(_types) ?? false;
    if (hasPerm) return true;
    return await _health.requestAuthorization(_types);
  }

  @override
  Future<Biometrics?> fetchLatest({required double activity}) async {
    try {
      await _ensureConfigured();
      final hasPerm = await _health.hasPermissions(_types) ?? false;
      if (!hasPerm) return null;

      final now = DateTime.now();
      final start = now.subtract(const Duration(minutes: 30));

      final points = await _health.getHealthDataFromTypes(
        types: _types,
        startTime: start,
        endTime: now,
      );

      if (points.isEmpty) return null;

      int? latestHr;
      DateTime? latestHrTime;
      int totalSteps = 0;
      double totalCalories = 0;

      for (final p in points) {
        if (p.type == HealthDataType.HEART_RATE) {
          final val = p.value;
          if (val is NumericHealthValue) {
            if (latestHrTime == null || p.dateTo.isAfter(latestHrTime)) {
              latestHrTime = p.dateTo;
              latestHr = val.numericValue.round();
            }
          }
        } else if (p.type == HealthDataType.STEPS) {
          final val = p.value;
          if (val is NumericHealthValue) {
            totalSteps += val.numericValue.round();
          }
        } else if (p.type == HealthDataType.ACTIVE_ENERGY_BURNED) {
          final val = p.value;
          if (val is NumericHealthValue) {
            totalCalories += val.numericValue.toDouble();
          }
        }
      }

      if (latestHr == null) return null;

      // Health Connect doğrudan cilt sıcaklığı/HRV sağlamadığında nabız ve aktiviteye göre makul türev
      final estimatedTemp = double.parse(
        (36.3 + ((latestHr - 70).clamp(0, 80) / 80) * 0.7 + activity * 0.25).toStringAsFixed(1),
      );
      final estimatedHrv = (72 - ((latestHr - 60).clamp(0, 90) * 0.45)).round().clamp(22, 105);

      return Biometrics(
        heartRate: latestHr,
        bodyTemp: estimatedTemp,
        hrv: estimatedHrv,
        simulated: false,
        updatedAt: latestHrTime ?? now,
        steps: totalSteps > 0 ? totalSteps : null,
        activeCalories: totalCalories > 0 ? double.parse(totalCalories.toStringAsFixed(1)) : null,
        sourceLabel: 'Redmi Watch 5 Lite (Health Connect)',
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Biometrics fallbackNext({required double activity}) => _fallback.fallbackNext(activity: activity);
}

final simulatedWatchSourceProvider = Provider<SimulatedWatchSource>((ref) => SimulatedWatchSource());

/// Biyometrik veri kaynağı. Varsayılan olarak Health Connect kullanır, veri yoksa simülasyona düşer.
final biometricSourceProvider = Provider<BiometricSource>(
  (ref) => HealthConnectWatchSource(ref.watch(simulatedWatchSourceProvider)),
);

class BiometricsNotifier extends StateNotifier<Biometrics> {
  BiometricsNotifier(this._ref, BiometricSource source)
      : _source = source,
        super(source.fallbackNext(activity: 0)) {
    _lastSteps = _ref.read(stepsProvider).steps;
    _lastTick = DateTime.now();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _tick());
  }

  final Ref _ref;
  final BiometricSource _source;
  late Timer _timer;
  late int _lastSteps;
  late DateTime _lastTick;
  double _activity = 0;
  bool _isFetching = false;

  /// Kullanıcı profil veya sağlık ekranından Health Connect iznini tetikleyip anında yeniler.
  Future<bool> connectWatch() async {
    if (_source is HealthConnectWatchSource) {
      final granted = await _source.requestPermissions();
      await _tick();
      return granted;
    }
    return false;
  }

  Future<void> refreshNow() => _tick();

  Future<void> _tick() async {
    if (_isFetching || !mounted) return;
    _isFetching = true;

    try {
      final now = DateTime.now();
      final steps = _ref.read(stepsProvider).steps;
      final seconds = now.difference(_lastTick).inMilliseconds / 1000;

      // Adım temposu (adım/dk) -> aktivite düzeyi. ~100 adım/dk = tempolu yürüyüş.
      final cadence = seconds > 0 ? (steps - _lastSteps) / seconds * 60 : 0;
      final instant = (cadence / 100).clamp(0.0, 1.5).toDouble();
      _activity = _activity * 0.7 + instant * 0.3;

      _lastSteps = steps;
      _lastTick = now;

      final realBiometrics = await _source.fetchLatest(activity: _activity);
      if (!mounted) return;

      if (realBiometrics != null) {
        state = realBiometrics;
      } else {
        state = _source.fallbackNext(activity: _activity);
      }
    } finally {
      _isFetching = false;
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}

final biometricsProvider = StateNotifierProvider<BiometricsNotifier, Biometrics>(
  (ref) => BiometricsNotifier(ref, ref.watch(biometricSourceProvider)),
);

/// Eski kodlarla uyum: sadece nabız.
final heartRateProvider = Provider<int>(
  (ref) => ref.watch(biometricsProvider.select((b) => b.heartRate)),
);