import 'dart:math';

import '../models/biometrics_model.dart';

/// Biyometrik veri kaynağı arayüzü.
/// Şimdi: SimulatedWatchSource. Son aşamada Health Connect / akıllı saat
/// kaynağı yazılıp sadece biometricSourceProvider içinde değiştirilecek;
/// uygulamanın geri kalanı etkilenmez.
abstract class BiometricSource {
  /// [activity]: 0 = dinlenme, 1 = tempolu yürüyüş, 1.5 = koşu.
  Biometrics next({required double activity});
}

/// Telefonun gerçek adım temposuna tepki veren simüle akıllı saat.
/// Dinlenirken nabız ~68, yürürken ~105, koşarken ~125 civarına yumuşakça çıkar.
class SimulatedWatchSource implements BiometricSource {
  final Random _rng = Random();
  double? _hr;
  double? _temp;
  double? _hrv;

  double _noise(double amplitude) => (_rng.nextDouble() * 2 - 1) * amplitude;

  @override
  Biometrics next({required double activity}) {
    final a = activity.clamp(0.0, 1.5).toDouble();

    final targetHr = 68 + a * 38 + _noise(2);
    final targetTemp = 36.5 + a * 0.4 + _noise(0.05);
    final targetHrv = 55 - a * 25 + _noise(3);

    final prevHr = _hr;
    final prevTemp = _temp;
    final prevHrv = _hrv;
    // Ani sıçramaları önlemek için hedefe yumuşak yaklaş.
    _hr = prevHr == null ? targetHr : prevHr + (targetHr - prevHr) * 0.3;
    _temp = prevTemp == null ? targetTemp : prevTemp + (targetTemp - prevTemp) * 0.15;
    _hrv = prevHrv == null ? targetHrv : prevHrv + (targetHrv - prevHrv) * 0.3;

    return Biometrics(
      heartRate: _hr!.round(),
      bodyTemp: double.parse(_temp!.toStringAsFixed(1)),
      hrv: max(15, min(90, _hrv!.round())),
      simulated: true,
      updatedAt: DateTime.now(),
    );
  }
}
