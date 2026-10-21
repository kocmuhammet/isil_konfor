import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/biometrics_model.dart';
import '../services/biometric_source.dart';
import 'steps_provider.dart';

/// Biyometrik veri kaynağı. Gerçek akıllı saat bağlanınca SADECE burası değişir.
final biometricSourceProvider = Provider<BiometricSource>((ref) => SimulatedWatchSource());

class BiometricsNotifier extends StateNotifier<Biometrics> {
  BiometricsNotifier(this._ref, BiometricSource source)
      : _source = source,
        super(source.next(activity: 0)) {
    _lastSteps = _ref.read(stepsProvider).steps;
    _lastTick = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _tick());
  }

  final Ref _ref;
  final BiometricSource _source;
  late Timer _timer;
  late int _lastSteps;
  late DateTime _lastTick;
  double _activity = 0;

  void _tick() {
    final now = DateTime.now();
    final steps = _ref.read(stepsProvider).steps;
    final seconds = now.difference(_lastTick).inMilliseconds / 1000;

    // Adım temposu (adım/dk) -> aktivite düzeyi. ~100 adım/dk = tempolu yürüyüş.
    final cadence = seconds > 0 ? (steps - _lastSteps) / seconds * 60 : 0;
    final instant = (cadence / 100).clamp(0.0, 1.5).toDouble();
    _activity = _activity * 0.7 + instant * 0.3;

    _lastSteps = steps;
    _lastTick = now;

    if (mounted) state = _source.next(activity: _activity);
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
