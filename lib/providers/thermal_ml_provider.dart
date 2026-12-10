import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/thermal_ml_model.dart';
import 'settings_provider.dart';

class ThermalMlNotifier extends StateNotifier<ThermalMlModel> {
  final SharedPreferences _prefs;

  ThermalMlNotifier(this._prefs) : super(ThermalMlModel.load(_prefs));

  Future<void> trainSample({
    required double temperatureC,
    required int humidity,
    required double windSpeedMs,
    required int heartRate,
    required int dailySteps,
    required int userVote,
    required double basePmv,
  }) async {
    // Kullanıcının verdiği oy (-2..+2) ile temel PMV arasındaki fark hedef kalıntıdır
    final targetResidual = (userVote.toDouble() - basePmv).clamp(-2.0, 2.0);
    final updated = state.update(
      temperatureC: temperatureC,
      humidity: humidity,
      windSpeedMs: windSpeedMs,
      heartRate: heartRate,
      dailySteps: dailySteps,
      targetResidual: targetResidual,
    );
    state = updated;
    await updated.save(_prefs);
  }

  Future<void> resetModel() async {
    final fresh = ThermalMlModel.initial();
    state = fresh;
    await fresh.save(_prefs);
  }
}

final thermalMlProvider =
    StateNotifierProvider<ThermalMlNotifier, ThermalMlModel>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThermalMlNotifier(prefs);
});