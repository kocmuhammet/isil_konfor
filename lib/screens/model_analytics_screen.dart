import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/feedback_model.dart';
import '../providers/feedback_provider.dart';
import '../providers/health_provider.dart';
import '../providers/steps_provider.dart';
import '../providers/thermal_ml_provider.dart';
import '../providers/weather_provider.dart';
import '../services/model_analytics_service.dart';
import '../services/thermal_ml_model.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';
import 'feedback_screen.dart';

class ModelAnalyticsScreen extends ConsumerWidget {
  const ModelAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    ref.watch(feedbackVersionProvider);

    final feedbacks = ref.watch(feedbackStoreProvider).items;
    final mlModel = ref.watch(thermalMlProvider);
    final personalOffset = ref.watch(personalOffsetProvider);
    final weather = ref.watch(weatherProvider).valueOrNull;
    final bio = ref.watch(biometricsProvider);
    final steps = ref.watch(stepsProvider).steps;

    final liveFeatures = weather == null
        ? null
        : ThermalMlModel.extractFeatures(
            temperatureC: weather.temperature,
            humidity: weather.humidity,
            windSpeedMs: weather.windSpeed,
            heartRate: (bio.connected && bio.heartRate > 0) ? bio.heartRate : 72,
            dailySteps: steps,
          );

    final report = ModelAnalyticsService.evaluate(
      feedbacks: feedbacks,
      currentModel: mlModel,
      currentPersonalOffset: personalOffset,
      liveNormalizedFeatures: liveFeatures,
    );

    final improved = report.maeImprovementPct > 0;

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Model Performansı & XAI',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Tez raporunu panoya kopyala',
            icon: Icon(Icons.copy_all_rounded, color: p.primary),
            onPressed: () async {
              final text = ModelAnalyticsService.buildThesisReport(report, mlModel);
              await Clipboard.setData(ClipboardData(text: text));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tez bulguları ve XAI raporu panoya kopyalandı.'),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
          children: [
            // 1) Gradyan Akademik Özet Hero Kartı
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF14B8A6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0D9488).withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.science_rounded, color: Colors.white, size: 14),
                                SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    'Prequential Walk-Forward Analizi',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'N = ${report.sampleCount}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    report.sampleCount == 0
                        ? 'Henüz Eğitim Örneği Yok'
                        : improved
                            ? 'Hata Oranında %${report.maeImprovementPct.toStringAsFixed(1)} İyileşme'
                            : 'Model Kalibrasyon Aşamasında',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    report.sampleCount == 0
                        ? 'Geri bildirim verdikçe Statik ASHRAE 55 ile Kişiselleştirilmiş Online Ridge SGD modeli burada karşılaştırılır.'
                        : improved
                            ? 'Klasik statik ASHRAE 55 denklemine kıyasla çevrimiçi öğrenen hibrit modelin ortalama mutlak hatası (MAE) ${report.staticMae.toStringAsFixed(2)} → ${report.hybridMae.toStringAsFixed(2)} PMV seviyesine indi.'
                            : 'Hibrit model henüz statik ASHRAE 55 modelinin önüne geçmedi (MAE ${report.staticMae.toStringAsFixed(2)} → ${report.hybridMae.toStringAsFixed(2)} PMV). Geri bildirim arttıkça yeniden değerlendirilir.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: Colors.white.withValues(alpha: 0.90),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _heroMetric(
                        'Kişisel ideal',
                        '${(22.0 + personalOffset).toStringAsFixed(1)}°C',
                      ),
                      _heroMetric(
                        '±0,5 PMV isabet',
                        '%${report.hybridWithinHalfPmvPct.toStringAsFixed(0)}',
                      ),
                      _heroMetric(
                        'Model bias',
                        '${mlModel.bias >= 0 ? '+' : ''}${mlModel.bias.toStringAsFixed(2)}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            _pilotSummaryCard(p, feedbacks),
            const SizedBox(height: 16),

            // 2) Statik ASHRAE 55 vs. Hibrit ML Karşılaştırma Tablosu
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.analytics_rounded, color: p.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Statik ASHRAE 55 vs. Hibrit ML',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: p.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text(
                            'Metrik',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            'Statik',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            'Hibrit ML',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: p.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  _metricRow(
                    p,
                    'MAE (Ort. Mutlak Hata)',
                    report.staticMae.toStringAsFixed(3),
                    report.hybridMae.toStringAsFixed(3),
                    better: report.hybridMae <= report.staticMae && report.sampleCount > 0,
                  ),
                  Divider(height: 16, color: p.border),
                  _metricRow(
                    p,
                    'RMSE (Kök Ort. Kare Hata)',
                    report.staticRmse.toStringAsFixed(3),
                    report.hybridRmse.toStringAsFixed(3),
                    better: report.hybridRmse <= report.staticRmse && report.sampleCount > 0,
                  ),
                  Divider(height: 16, color: p.border),
                  _metricRow(
                    p,
                    '±0.5 PMV İsabet Oranı',
                    '%${report.staticWithinHalfPmvPct.toStringAsFixed(1)}',
                    '%${report.hybridWithinHalfPmvPct.toStringAsFixed(1)}',
                    better: report.hybridWithinHalfPmvPct >= report.staticWithinHalfPmvPct &&
                        report.sampleCount > 0,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3) Kümülatif Hata Öğrenme Eğrisi (Learning Curve)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.show_chart_rounded, color: p.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Çevrimiçi Öğrenme Eğrisi (MAE)',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.bold,
                                color: p.textPrimary,
                              ),
                            ),
                            Text(
                              'Örnek sayısı arttıkça tahmin hatasının değişimi',
                              style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (!report.hasEnoughData)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.background,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.border),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Öğrenme eğrisini çizmek için en az 2 geri bildirim gereklidir (Mevcut: ${report.sampleCount}).',
                            style: TextStyle(fontSize: 12.5, color: p.textSecondary, height: 1.4),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const FeedbackScreen()),
                            ),
                            icon: const Icon(Icons.rate_review_rounded, size: 18),
                            label: const Text('Geri Bildirim Ekle'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    Row(
                      children: [
                        _legendDot(const Color(0xFFF97316), 'Statik ASHRAE 55', p),
                        const SizedBox(width: 16),
                        _legendDot(const Color(0xFF0D9488), 'Hibrit ML (Ridge SGD)', p),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 190,
                      child: _LearningCurveChart(curve: report.curve, p: p),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 4) XAI (Açıklanabilir Yapay Zeka) Özellik Önem Düzeyleri
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.psychology_rounded, color: p.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'XAI · Özellik Önem Düzeyleri',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.bold,
                                color: p.textPrimary,
                              ),
                            ),
                            Text(
                              'Kişisel konfor kararınıza parametrelerin ağırlık etkisi',
                              style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < report.features.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _FeatureBar(
                      feature: report.features[i],
                      trained: mlModel.sampleCount > 0,
                      p: p,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 5) Tez Dışa Aktarım Kartı
            AppCard(
              color: p.primarySoft,
              borderColor: p.primary.withValues(alpha: 0.22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.school_rounded, color: p.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Akademik Bulgular Çıktısı',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'MAE, RMSE, tutarlılık oranı ve L2 düzenlileştirmeli ağırlık vektörünü (w₁…w₅) bitirme tezi tablolarınıza eklemek için tek dokunuşla kopyalayabilirsiniz.',
                    style: TextStyle(fontSize: 12.5, color: p.textPrimary, height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final text = ModelAnalyticsService.buildThesisReport(report, mlModel);
                        await Clipboard.setData(ClipboardData(text: text));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Tez bulguları ve XAI raporu panoya kopyalandı.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.content_copy_rounded, size: 18),
                      label: const Text('Tez Tablosu Raporunu Kopyala'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  /// Pilot çalışma için kullanıcı bazında veri özeti: toplam/dış/iç oy sayısı,
  /// kapsanan gün sayısı ve oy dağılımı.
  Widget _pilotSummaryCard(AppPalette p, List<ComfortFeedback> items) {
    const labels = {-2: 'Çok üşüdüm', -1: 'Serin', 0: 'Normal', 1: 'Sıcak', 2: 'Terledim'};
    const colors = {
      -2: Color(0xFF2563EB),
      -1: Color(0xFF38BDF8),
      0: Color(0xFF14B8A6),
      1: Color(0xFFF59E0B),
      2: Color(0xFFEF4444),
    };
    final total = items.length;
    final indoor = items.where((f) => f.indoor).length;
    final outdoor = total - indoor;
    final days = items.map((f) => DateTime(f.time.year, f.time.month, f.time.day)).toSet();
    final sorted = [...items]..sort((a, b) => a.time.compareTo(b.time));
    String fmt(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
    final range = total == 0 ? '—' : '${fmt(sorted.first.time)} – ${fmt(sorted.last.time)}';
    final counts = {for (final v in labels.keys) v: items.where((f) => f.vote == v).length};
    final maxCount = counts.values.fold<int>(0, (m, c) => c > m ? c : m);

    Widget stat(String label, String value) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              color: p.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: p.textPrimary)),
                ),
                const SizedBox(height: 2),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: p.textSecondary)),
              ],
            ),
          ),
        );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: p.primarySoft, borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.fact_check_rounded, color: p.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Pilot Veri Özeti',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5, color: p.textPrimary)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Bu cihazdaki geri bildirimler: $range (${days.length} gün)',
              style: TextStyle(fontSize: 12.5, color: p.textSecondary)),
          const SizedBox(height: 12),
          Row(
            children: [
              stat('Toplam oy', '$total'),
              stat('Dış mekân', '$outdoor'),
              stat('İç mekân', '$indoor'),
            ],
          ),
          const SizedBox(height: 14),
          for (final v in labels.keys)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    child: Text(labels[v]!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: p.textPrimary)),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: maxCount == 0 ? 0 : counts[v]! / maxCount,
                        minHeight: 10,
                        backgroundColor: p.border,
                        valueColor: AlwaysStoppedAnimation<Color>(colors[v]!),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 28,
                    child: Text('${counts[v]}',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.textPrimary)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _heroMetric(String label, String value) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 28,
              child: Center(
                child: Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, height: 1.2, color: Colors.white.withValues(alpha: 0.85)),
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricRow(
    AppPalette p,
    String title,
    String staticVal,
    String hybridVal, {
    required bool better,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              title,
              style: TextStyle(fontSize: 12.5, color: p.textPrimary),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              staticVal,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: p.textSecondary, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            flex: 3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: better
                    ? const Color(0xFF10B981).withValues(alpha: 0.14)
                    : p.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                hybridVal,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: better ? const Color(0xFF059669) : p.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String text, AppPalette p) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(fontSize: 11.5, color: p.textSecondary)),
      ],
    );
  }
}

class _LearningCurveChart extends StatelessWidget {
  final List<LearningCurvePoint> curve;
  final AppPalette p;

  const _LearningCurveChart({required this.curve, required this.p});

  @override
  Widget build(BuildContext context) {
    final staticSpots = [
      for (final pt in curve) FlSpot(pt.step.toDouble(), pt.staticCumMae),
    ];
    final hybridSpots = [
      for (final pt in curve) FlSpot(pt.step.toDouble(), pt.hybridCumMae),
    ];

    var maxY = 1.0;
    for (final pt in curve) {
      if (pt.staticCumMae > maxY) maxY = pt.staticCumMae;
      if (pt.hybridCumMae > maxY) maxY = pt.hybridCumMae;
    }
    maxY = (maxY * 1.2).clamp(0.5, 4.0);

    return LineChart(
      LineChartData(
        minX: 1,
        maxX: curve.length.toDouble(),
        minY: 0,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(color: p.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              getTitlesWidget: (v, _) => Text(
                v.toStringAsFixed(1),
                style: TextStyle(fontSize: 10, color: p.textSecondary),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: (curve.length / 5).ceilToDouble().clamp(1, 50),
              getTitlesWidget: (v, _) => Text(
                '#${v.toInt()}',
                style: TextStyle(fontSize: 10, color: p.textSecondary),
              ),
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: staticSpots,
            isCurved: true,
            color: const Color(0xFFF97316),
            barWidth: 2.5,
            dotData: FlDotData(show: curve.length <= 12),
          ),
          LineChartBarData(
            spots: hybridSpots,
            isCurved: true,
            color: const Color(0xFF0D9488),
            barWidth: 3.0,
            dotData: FlDotData(show: curve.length <= 12),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xFF0D9488).withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureBar extends StatelessWidget {
  final FeatureAttribution feature;
  final bool trained;
  final AppPalette p;

  const _FeatureBar({
    required this.feature,
    required this.trained,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = feature.weight >= 0;
    final barColor = !trained
        ? p.textSecondary
        : (isPositive ? const Color(0xFFF97316) : const Color(0xFF0D9488));

    final directionText = !trained
        ? 'Eğitim bekleniyor'
        : (isPositive ? 'Sıcaklık algısını artırır (+w)' : 'Soğuk hassasiyetini artırır (-w)');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                feature.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
            ),
            Text(
              'w=${feature.weight >= 0 ? '+' : ''}${feature.weight.toStringAsFixed(3)} · %${feature.importancePct.toStringAsFixed(1)}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: barColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (feature.importancePct / 100.0).clamp(0.02, 1.0),
            minHeight: 8,
            backgroundColor: p.background,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                directionText,
                style: TextStyle(fontSize: 11, color: p.textSecondary),
              ),
            ),
            if (feature.liveContribution != null)
              Text(
                'Anlık etki: ${feature.liveContribution! >= 0 ? '+' : ''}${feature.liveContribution!.toStringAsFixed(2)} PMV',
                style: TextStyle(fontSize: 10.5, color: p.textSecondary),
              ),
          ],
        ),
      ],
    );
  }
}