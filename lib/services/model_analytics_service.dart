import 'dart:math' as math;

import '../models/feedback_model.dart';
import 'feedback_store.dart';
import 'thermal_ml_model.dart';

class FeatureAttribution {
  final String key;
  final String label;
  final String unitHint;
  final double weight;
  final double importancePct; // 0..100 mutlak ağırlık payı
  final double? liveContribution; // Anlık PMV katkısı (w_i * x_i * confidence)

  const FeatureAttribution({
    required this.key,
    required this.label,
    required this.unitHint,
    required this.weight,
    required this.importancePct,
    this.liveContribution,
  });
}

class LearningCurvePoint {
  final int step; // 1..N
  final double staticCumMae;
  final double hybridCumMae;
  final int userVote;
  final double staticPred;
  final double hybridPred;

  const LearningCurvePoint({
    required this.step,
    required this.staticCumMae,
    required this.hybridCumMae,
    required this.userVote,
    required this.staticPred,
    required this.hybridPred,
  });
}

class ModelBenchmarkReport {
  final int sampleCount;
  final double staticMae;
  final double hybridMae;
  final double staticRmse;
  final double hybridRmse;
  final double maeImprovementPct;
  final double rmseImprovementPct;
  final double staticWithinHalfPmvPct;
  final double hybridWithinHalfPmvPct;
  final double personalOffsetC;
  final double bias;
  final List<FeatureAttribution> features;
  final List<LearningCurvePoint> curve;

  const ModelBenchmarkReport({
    required this.sampleCount,
    required this.staticMae,
    required this.hybridMae,
    required this.staticRmse,
    required this.hybridRmse,
    required this.maeImprovementPct,
    required this.rmseImprovementPct,
    required this.staticWithinHalfPmvPct,
    required this.hybridWithinHalfPmvPct,
    required this.personalOffsetC,
    required this.bias,
    required this.features,
    required this.curve,
    this.indoorCount = 0,
  });

  /// Değerlendirmeye alınmayan iç mekân oyu sayısı.
  final int indoorCount;

  bool get hasEnoughData => sampleCount >= 2;
}

class ModelAnalyticsService {
  ModelAnalyticsService._();

  static const List<(String, String, String)> _featureMeta = [
    ('temp', 'Dış Ortam Sıcaklığı', '°C'),
    ('humidity', 'Bağıl Nem Oranı', '%'),
    ('wind', 'Rüzgar Hızı', 'km/sa'),
    ('heartRate', 'Kalp Atış Hızı (Nabız)', 'bpm'),
    ('steps', 'Günlük Aktivite Düzeyi', 'adım'),
  ];

  /// Kronolojik geri bildirimler üzerinde sıfır veri sızıntılı (Prequential Walk-Forward)
  /// Statik ASHRAE 55 vs. Kişiselleştirilmiş Hibrit ML karşılaştırması yapar.
  static ModelBenchmarkReport evaluate({
    required List<ComfortFeedback> feedbacks,
    required ThermalMlModel currentModel,
    required double currentPersonalOffset,
    List<double>? liveNormalizedFeatures,
  }) {
    final indoorCount = feedbacks.where((f) => f.indoor).length;
    final sorted = feedbacks.where((f) => !f.indoor).toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    final n = sorted.length;

    // Prequential simülasyon için sıfırdan başlayan çevrimiçi model ve geçmiş penceresi
    var simModel = ThermalMlModel(
      weights: List<double>.filled(5, 0.0),
      learningRate: currentModel.learningRate,
      l2Penalty: currentModel.l2Penalty,
    );
    final seenForOffset = <ComfortFeedback>[];

    double staticAbsSum = 0.0;
    double hybridAbsSum = 0.0;
    double staticSqSum = 0.0;
    double hybridSqSum = 0.0;
    int staticHits = 0;
    int hybridHits = 0;

    final curve = <LearningCurvePoint>[];

    for (var i = 0; i < n; i++) {
      final fb = sorted[i];
      final yTrue = fb.vote.toDouble();

      // 1) Statik ASHRAE 55 tahmini (kişiselleştirme ve ML olmadan)
      final staticPmv = ((fb.effTemp - 21.5) / 4.2).clamp(-3.0, 3.0).toDouble();

      // 2) O ana kadar görülen örneklerle kişisel eşik + çevrimiçi ML tahmini
      final offsetSoFar = _computeOffset(seenForOffset);
      final basePmv = ((fb.effTemp - offsetSoFar - 21.5) / 4.2).clamp(-3.0, 3.0).toDouble();
      final windMs = fb.windKmh / 3.6;
      final mlAdj = simModel.predictAdjustment(
        temperatureC: fb.temp,
        humidity: fb.humidity,
        windSpeedMs: windMs,
        heartRate: fb.heartRate,
        dailySteps: fb.steps,
      );
      final hybridPmv = (basePmv + mlAdj).clamp(-3.0, 3.0).toDouble();

      // Hata metriklerini biriktir
      final errStatic = (yTrue - staticPmv).abs();
      final errHybrid = (yTrue - hybridPmv).abs();

      staticAbsSum += errStatic;
      hybridAbsSum += errHybrid;
      staticSqSum += errStatic * errStatic;
      hybridSqSum += errHybrid * errHybrid;

      if (errStatic <= 0.5) staticHits++;
      if (errHybrid <= 0.5) hybridHits++;

      final step = i + 1;
      curve.add(
        LearningCurvePoint(
          step: step,
          staticCumMae: staticAbsSum / step,
          hybridCumMae: hybridAbsSum / step,
          userVote: fb.vote,
          staticPred: staticPmv,
          hybridPred: hybridPmv,
        ),
      );

      // 3) Test adımından sonra modeli ve kişisel eşik havuzunu güncelle
      final residual = (yTrue - basePmv).clamp(-2.0, 2.0);
      simModel = simModel.update(
        temperatureC: fb.temp,
        humidity: fb.humidity,
        windSpeedMs: windMs,
        heartRate: fb.heartRate,
        dailySteps: fb.steps,
        targetResidual: residual,
      );
      seenForOffset.add(fb);
    }

    final staticMae = n == 0 ? 0.0 : staticAbsSum / n;
    final hybridMae = n == 0 ? 0.0 : hybridAbsSum / n;
    final staticRmse = n == 0 ? 0.0 : math.sqrt(staticSqSum / n);
    final hybridRmse = n == 0 ? 0.0 : math.sqrt(hybridSqSum / n);

    final maeImp = staticMae > 1e-6
        ? ((staticMae - hybridMae) / staticMae) * 100.0
        : 0.0;
    final rmseImp = staticRmse > 1e-6
        ? ((staticRmse - hybridRmse) / staticRmse) * 100.0
        : 0.0;

    final staticAcc = n == 0 ? 0.0 : (staticHits / n) * 100.0;
    final hybridAcc = n == 0 ? 0.0 : (hybridHits / n) * 100.0;

    // XAI: Güncel model ağırlıklarından küresel önem düzeyleri ve anlık katkılar
    final absSum = currentModel.weights.fold<double>(0.0, (s, w) => s + w.abs());
    final confidence = currentModel.sampleCount == 0
        ? 0.0
        : (currentModel.sampleCount / 10.0).clamp(0.1, 1.0);

    final features = <FeatureAttribution>[];
    for (var i = 0; i < _featureMeta.length; i++) {
      final w = i < currentModel.weights.length ? currentModel.weights[i] : 0.0;
      final pct = absSum > 1e-6 ? (w.abs() / absSum) * 100.0 : 20.0;
      final liveContrib = (liveNormalizedFeatures != null &&
              i < liveNormalizedFeatures.length &&
              currentModel.sampleCount > 0)
          ? w * liveNormalizedFeatures[i] * confidence
          : null;

      features.add(
        FeatureAttribution(
          key: _featureMeta[i].$1,
          label: _featureMeta[i].$2,
          unitHint: _featureMeta[i].$3,
          weight: w,
          importancePct: pct,
          liveContribution: liveContrib,
        ),
      );
    }
    features.sort((a, b) => b.importancePct.compareTo(a.importancePct));

    return ModelBenchmarkReport(
      sampleCount: n,
      staticMae: staticMae,
      hybridMae: hybridMae,
      staticRmse: staticRmse,
      hybridRmse: hybridRmse,
      maeImprovementPct: maeImp,
      rmseImprovementPct: rmseImp,
      staticWithinHalfPmvPct: staticAcc,
      hybridWithinHalfPmvPct: hybridAcc,
      personalOffsetC: currentPersonalOffset,
      bias: currentModel.bias,
      features: features,
      curve: curve,
      indoorCount: indoorCount,
    );
  }

  static double _computeOffset(List<ComfortFeedback> items) {
    if (items.length < FeedbackStore.minForPersonalization) return 0.0;
    final recent = items.length > 40 ? items.sublist(items.length - 40) : items;
    final mean = recent
            .map((f) => f.effTemp - FeedbackStore.degreesPerVote * f.vote)
            .reduce((a, b) => a + b) /
        recent.length;
    return (mean - 22.0).clamp(-6.0, 6.0).toDouble();
  }

  /// Bitirme tezinin Bulgular bölümüne doğrudan yapıştırılabilir özet rapor üretir.
  static String buildThesisReport(
    ModelBenchmarkReport report,
    ThermalMlModel model,
  ) {
    final buf = StringBuffer()
      ..writeln('=== ISIL KONFOR KİŞİSELLEŞTİRİLMİŞ ML & XAI TEZ RAPORU ===')
      ..writeln('Model Mimarisi: Hibrit ASHRAE 55 + Online Ridge SGD (L2=${model.l2Penalty}, lr0=${model.learningRate})')
      ..writeln('Değerlendirme Yöntemi: Prequential (Test-Then-Train) Walk-Forward Doğrulama')
      ..writeln('Değerlendirilen Dış Mekân Örneği (N): ${report.sampleCount}')
      ..writeln('Değerlendirme Dışı İç Mekân Oyu: ${report.indoorCount}')
      ..writeln('Öğrenilen Kişisel Isıl Eşik Kayması: ${report.personalOffsetC >= 0 ? '+' : ''}${report.personalOffsetC.toStringAsFixed(2)} °C (İdeal: ${(22.0 + report.personalOffsetC).toStringAsFixed(2)} °C)')
      ..writeln('Model Bias (b): ${report.bias >= 0 ? '+' : ''}${report.bias.toStringAsFixed(4)}')
      ..writeln()
      ..writeln('--- PERFORMANS KARŞILAŞTIRMASI (STATİK ASHRAE 55 vs. HİBRİT ML) ---')
      ..writeln('Statik ASHRAE 55 MAE : ${report.staticMae.toStringAsFixed(3)} PMV')
      ..writeln('Hibrit ML MAE        : ${report.hybridMae.toStringAsFixed(3)} PMV (Değişim: ${report.maeImprovementPct >= 0 ? '-' : '+'}${report.maeImprovementPct.abs().toStringAsFixed(1)}\%)') ..writeln('Statik ASHRAE 55 RMSE:${report.staticRmse.toStringAsFixed(3)} PMV')
      ..writeln('Hibrit ML RMSE       : ${report.hybridRmse.toStringAsFixed(3)} PMV (Değişim: ${report.rmseImprovementPct >= 0 ? '-' : '+'}${report.rmseImprovementPct.abs().toStringAsFixed(1)}%)')
      ..writeln('±0.5 PMV Tutarlılık  : Statik %${report.staticWithinHalfPmvPct.toStringAsFixed(1)} -> Hibrit \%${report.hybridWithinHalfPmvPct.toStringAsFixed(1)}')
      ..writeln()
      ..writeln('--- XAI ÖZELLİK ÖNEM DÜZEYLERİ VE AĞIRLIK VEKTÖRÜ ---');

    for (final f in report.features) {
      final sign = f.weight >= 0 ? '+' : '';
      buf.writeln(
        '• ${f.label}: \%${f.importancePct.toStringAsFixed(1)} (w = $sign${f.weight.toStringAsFixed(4)})',
      );
    }
    return buf.toString();
  }
}