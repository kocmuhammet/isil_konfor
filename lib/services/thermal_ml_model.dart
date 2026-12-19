import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

/// ASHRAE 55 fiziksel PMV tahmini ile kullanıcının gerçek termal hissi
/// arasındaki kişisel sapmayı çevrimiçi öğrenen L2 düzenlileştirmeli
/// lineer regresyon (Online Ridge SGD) modeli.
class ThermalMlModel {
  static const String _storageKey = 'thermal_ml_weights_v1';
  static const int _featureCount = 5;

  final List<double> weights;
  final double bias;
  final int sampleCount;
  final double learningRate;
  final double l2Penalty;

  const ThermalMlModel({
    required this.weights,
    this.bias = 0.0,
    this.sampleCount = 0,
    this.learningRate = 0.06,
    this.l2Penalty = 0.01,
  });

  factory ThermalMlModel.initial() => ThermalMlModel(
        weights: List<double>.filled(_featureCount, 0.0),
      );

  factory ThermalMlModel.load(SharedPreferences prefs) {
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return ThermalMlModel.initial();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final list = (map['weights'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          List<double>.filled(_featureCount, 0.0);
      if (list.length != _featureCount) return ThermalMlModel.initial();
      return ThermalMlModel(
        weights: list,
        bias: (map['bias'] as num?)?.toDouble() ?? 0.0,
        sampleCount: (map['sampleCount'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return ThermalMlModel.initial();
    }
  }

  Future<void> save(SharedPreferences prefs) async {
    final payload = jsonEncode({
      'weights': weights,
      'bias': bias,
      'sampleCount': sampleCount,
    });
    await prefs.setString(_storageKey, payload);
  }

  /// Çevresel ve biyometrik verileri [-1, 1] / [0, 1] aralığına normalize eder.
  static List<double> extractFeatures({
    required double temperatureC,
    required int humidity,
    required double windSpeedMs,
    required int heartRate,
    required int dailySteps,
  }) {
    final tempNorm = ((temperatureC - 20.0) / 20.0).clamp(-1.5, 1.5);
    final humNorm = ((humidity - 50.0) / 50.0).clamp(-1.0, 1.0);
    final windKmh = windSpeedMs * 3.6;
    final windNorm = (windKmh / 40.0).clamp(0.0, 1.5);
    // Saat bağlı değilse nabız 0 gelir: bu durumda nötr (72 atım/dk) kabul edilir,
    // aksi halde 0 değeri modele "çok düşük nabız" gibi yanlış bir sinyal verirdi.
    final hrEff = heartRate > 0 ? heartRate : 72;
    final hrNorm = ((hrEff - 72.0) / 40.0).clamp(-1.0, 1.5);
    final activityNorm = (dailySteps / 10000.0).clamp(0.0, 1.5);
    return [tempNorm, humNorm, windNorm, hrNorm, activityNorm];
  }

  /// Öğrenilen ağırlıklara göre kişisel PMV düzeltme katsayısını hesaplar.
  double predictAdjustment({
    required double temperatureC,
    required int humidity,
    required double windSpeedMs,
    required int heartRate,
    required int dailySteps,
  }) {
    if (sampleCount == 0) return 0.0;
    final x = extractFeatures(
      temperatureC: temperatureC,
      humidity: humidity,
      windSpeedMs: windSpeedMs,
      heartRate: heartRate,
      dailySteps: dailySteps,
    );

    var rawPred = bias;
    for (var i = 0; i < _featureCount; i++) {
      rawPred += weights[i] * x[i];
    }

    // İlk 10 örnekte fiziksel modelden öğrenilen modele yumuşak geçiş
    final confidence = (sampleCount / 10.0).clamp(0.1, 1.0);
    return (rawPred * confidence).clamp(-0.8, 0.8);
  }

  /// Yeni geri bildirim geldiğinde ağırlıkları Stokastik Gradyan İnişi (SGD) ile günceller.
  ThermalMlModel update({
    required double temperatureC,
    required int humidity,
    required double windSpeedMs,
    required int heartRate,
    required int dailySteps,
    required double targetResidual,
  }) {
    final x = extractFeatures(
      temperatureC: temperatureC,
      humidity: humidity,
      windSpeedMs: windSpeedMs,
      heartRate: heartRate,
      dailySteps: dailySteps,
    );

    var currentPred = bias;
    for (var i = 0; i < _featureCount; i++) {
      currentPred += weights[i] * x[i];
    }

    final error = (targetResidual - currentPred).clamp(-2.5, 2.5);
    // Örnek sayısı arttıkça öğrenme hızını kademeli azalt
    final effectiveLr = learningRate / math.sqrt(1.0 + sampleCount * 0.15);

    final nextWeights = List<double>.generate(_featureCount, (i) {
      final grad = error * x[i] - l2Penalty * weights[i];
      return (weights[i] + effectiveLr * grad).clamp(-1.0, 1.0);
    });
    final nextBias = (bias + effectiveLr * error).clamp(-0.8, 0.8);

    return ThermalMlModel(
      weights: nextWeights,
      bias: nextBias,
      sampleCount: sampleCount + 1,
      learningRate: learningRate,
      l2Penalty: l2Penalty,
    );
  }
}