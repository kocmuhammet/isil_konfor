import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/weather_model.dart';
import '../providers/feedback_provider.dart';
import '../providers/health_provider.dart';
import '../providers/location_provider.dart';
import '../providers/steps_provider.dart';
import '../providers/thermal_ml_provider.dart';
import '../providers/weather_provider.dart';
import '../services/comfort_service.dart';
import '../services/permission_flow.dart';
import '../utils/app_theme.dart';
import '../utils/error_messages.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';

class RecommendationsScreen extends ConsumerStatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  ConsumerState<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends ConsumerState<RecommendationsScreen> {
  String? _lastHeadline;
  final Set<int> _removedBaseIndices = <int>{};
  final Set<int> _addedExtraIndices = <int>{};

  Future<void> _refresh() async {
    ref.invalidate(positionProvider);
    await ref.read(biometricsProvider.notifier).refreshNow();
    try {
      await ref.read(weatherProvider.future);
    } catch (_) {}
  }

  void _syncSimulationState(String headline) {
    if (_lastHeadline != headline) {
      _lastHeadline = headline;
      _removedBaseIndices.clear();
      _addedExtraIndices.clear();
    }
  }

  void _resetSimulation() {
    setState(() {
      _removedBaseIndices.clear();
      _addedExtraIndices.clear();
    });
  }

  void _showInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Öneri ve Biyofiziksel Model'),
        content: const SingleChildScrollView(
          child: Text(
            '1) Etkin sıcaklık ve Termoregülasyon: Hissedilen sıcaklık üzerine nabız kaynaklı '
            'metabolik ısı üretimi eklenir; uyku borcu (<7.0 sa) veya düşük HRV (<35 ms) varsa '
            'soğuk hassasiyeti düzeltmesi uygulanır.\n\n'
            '2) ASHRAE 55 PMV & ISO 7730 PPD: 21.5 °C nötr kabul edilir ve çevrimiçi Ridge SGD '
            'modeli kişisel sapmayı ayarlar. PPD, beklenen memnuniyetsizlik yüzdesini gösterir.\n\n'
            '3) Kapalı Döngü Giysi Yalıtımı (clo) & Gün İçi ΔT: Parçalara dokunarak katmanları '
            'açıp kapatabilir, ayrıca 12 saatlik sıcaklık dalgalanmasına (ΔT) göre proaktif '
            'katmanlama uyarılarını takip edebilirsiniz.\n\n'
            'Not: Bu bir tıbbi tavsiye değildir.',
            style: TextStyle(height: 1.4),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final weatherAsync = ref.watch(weatherProvider);
    final bio = ref.watch(biometricsProvider);
    final stepsState = ref.watch(stepsProvider);
    final personalOffset = ref.watch(personalOffsetProvider);
    final mlModel = ref.watch(thermalMlProvider);
    final weather = weatherAsync.valueOrNull;

    final evalHr = (bio.connected && bio.heartRate > 0) ? bio.heartRate : 72;
    final evalHrv = bio.connected ? bio.hrv : 0;
    final evalSleep = bio.connected ? bio.sleepHours : 0.0;
    final effectiveSteps = bio.connected ? stepsState.steps : 0;

    final mlAdj = weather == null
        ? 0.0
        : mlModel.predictAdjustment(
            temperatureC: weather.temperature,
            humidity: weather.humidity,
            windSpeedMs: weather.windSpeed,
            heartRate: evalHr,
            dailySteps: effectiveSteps,
          );

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Yapay Zeka Önerisi',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Öneri nasıl üretiliyor?',
            icon: Icon(Icons.info_outline_rounded, color: p.textPrimary),
            onPressed: () => _showInfo(context),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: p.primary,
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
            children: [
              if (weatherAsync.hasError && !weatherAsync.isLoading)
                _ErrorBox(
                  message: friendlyError(weatherAsync.error),
                  onRetry: _refresh,
                  onGrant: weatherAsync.error is LocationPermissionException
                      ? () => requestLocationPermission(ref)
                      : null,
                )
              else if (weather == null)
                SizedBox(
                  height: 240,
                  child: Center(child: CircularProgressIndicator(color: p.primary)),
                )
              else
                ..._buildContent(
                  context,
                  p,
                  weather,
                  ComfortService.evaluate(
                    weather,
                    heartRate: evalHr,
                    personalOffset: personalOffset,
                    mlAdjustment: mlAdj,
                    hrv: evalHrv,
                    sleepHours: evalSleep,
                  ),
                ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildContent(
    BuildContext context,
    AppPalette p,
    WeatherModel w,
    ComfortAdvice a,
  ) {
    _syncSimulationState(a.headline);

    double selectedClo = 0.0;
    for (var i = 0; i < a.outfit.length; i++) {
      if (!_removedBaseIndices.contains(i)) {
        selectedClo += a.outfit[i].clo;
      }
    }
    for (final idx in _addedExtraIndices) {
      selectedClo += ComfortService.optionalLayers[idx].clo;
    }

    final sim = ComfortService.simulateClothing(
      weather: w,
      baseAdvice: a,
      selectedClo: selectedClo,
    );

    final shadowColor = AppTheme.thermalShadowColor(w.feelsLike);

    return [
      // 1) Dinamik Termal Konfor Hero Kartı
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppTheme.thermalGradient(w.feelsLike),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: shadowColor.withValues(alpha: 0.26),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Isıl His: ${a.sensation}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'PMV ${a.pmv >= 0 ? '+' : ''}${a.pmv.toStringAsFixed(2)} · PPD %${a.ppd.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(a.icon, size: 38, color: a.color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                a.level,
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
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
                              '${a.score}/100',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: shadowColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        a.summary,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.92),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
              ),
              child: Row(
                children: [
                  _HeroEnvItem(Icons.thermostat_rounded, 'Sıcaklık', '${w.temperature.round()}°C'),
                  _HeroEnvItem(Icons.water_drop_rounded, 'Nem', '%${w.humidity}'),
                  _HeroEnvItem(Icons.air_rounded, 'Rüzgar', '${(w.windSpeed * 3.6).round()} km/s'),
                  _HeroEnvItem(Icons.wb_sunny_rounded, 'UV', '${w.uvIndex.round()} (${w.uvLabel})'),
                  _HeroEnvItem(Icons.eco_rounded, 'Hava', w.aqiLabel),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),

      // 2) Etkileşimli Kapalı Döngü Giysi Yalıtımı (I_cl) & PPD Simülatörü Kartı
      AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: p.primarySoft,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(Icons.checkroom_rounded, color: p.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Önerilen Kombin & I_cl Simülatörü',
                        style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                      ),
                      Text(
                        a.headline,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: p.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (sim.isModified)
                  TextButton.icon(
                    onPressed: _resetSimulation,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.restart_alt_rounded, size: 16),
                    label: const Text('Sıfırla', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Parçalara dokunarak üzerinizden çıkarabilir veya aşağıdan ek katman ekleyip ISO 7730 PPD etkisini test edebilirsiniz.',
              style: TextStyle(fontSize: 11.5, color: p.textSecondary, height: 1.35),
            ),
            const SizedBox(height: 12),

            AdaptiveGrid(
              minItemWidth: 78,
              maxColumns: 4,
              spacing: 8,
              children: [
                for (var i = 0; i < a.outfit.length; i++)
                  _OutfitTile(
                    item: a.outfit[i],
                    selected: !_removedBaseIndices.contains(i),
                    onTap: () {
                      setState(() {
                        if (_removedBaseIndices.contains(i)) {
                          _removedBaseIndices.remove(i);
                        } else {
                          _removedBaseIndices.add(i);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),

            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < ComfortService.optionalLayers.length; i++)
                  FilterChip(
                    selected: _addedExtraIndices.contains(i),
                    label: Text(
                      '+ ${ComfortService.optionalLayers[i].label} (${ComfortService.optionalLayers[i].clo.toStringAsFixed(2)} clo)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: _addedExtraIndices.contains(i) ? p.primary : p.textPrimary,
                      ),
                    ),
                    selectedColor: p.primarySoft,
                    backgroundColor: p.background,
                    side: BorderSide(
                      color: _addedExtraIndices.contains(i) ? p.primary : p.border,
                    ),
                    checkmarkColor: p.primary,
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _addedExtraIndices.add(i);
                        } else {
                          _addedExtraIndices.remove(i);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: sim.isModified ? p.primarySoft : p.background,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: sim.isModified ? p.primary.withValues(alpha: 0.35) : p.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _SimMetricCell(
                        label: 'Toplam I_cl',
                        value: '${sim.selectedClo.toStringAsFixed(2)} clo',
                        badge: sim.isModified
                            ? '${sim.cloDelta >= 0 ? '+' : ''}${sim.cloDelta.toStringAsFixed(2)}'
                            : null,
                        p: p,
                      ),
                      _SimMetricCell(
                        label: 'Simüle PMV',
                        value: '${sim.simulatedPmv >= 0 ? '+' : ''}${sim.simulatedPmv.toStringAsFixed(2)}',
                        p: p,
                      ),
                      _SimMetricCell(
                        label: 'ISO 7730 PPD',
                        value: '%${sim.simulatedPpd.toStringAsFixed(1)}',
                        p: p,
                      ),
                      _SimMetricCell(
                        label: 'Konfor Skoru',
                        value: '${sim.simulatedScore}/100',
                        p: p,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    sim.interpretation,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: p.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              a.detail,
              style: TextStyle(fontSize: 12, color: p.textSecondary, height: 1.4),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),

      // 2.5) Gün İçi Termal Dalgalanma (ΔT) & Proaktif Katmanlama Kartı
      if (a.diurnal != null) ...[
        _DiurnalForecastCard(diurnal: a.diurnal!, hourly: w.hourly, p: p),
        const SizedBox(height: 16),
      ],

      // 3) Neden Bu Öneri?
      AppCard(
        color: p.primarySoft,
        borderColor: p.primary.withValues(alpha: 0.20),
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
                  child: Icon(Icons.psychology_alt_rounded, color: p.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Neden Bu Öneri?',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _ModelBadge(
                  label: 'Giysi Yalıtımı: ${a.totalClo.toStringAsFixed(2)} clo',
                  p: p,
                ),
                _ModelBadge(
                  label: 'ISO 7730 PPD: %${a.ppd.toStringAsFixed(1)}',
                  p: p,
                ),
                if (a.diurnal != null)
                  _ModelBadge(
                    label: '12s ΔT: ${a.diurnal!.swingC.toStringAsFixed(1)}°C',
                    p: p,
                  ),
                if (a.thermoregulationShiftC.abs() >= 0.1)
                  _ModelBadge(
                    label:
                        'Termoregülasyon: ${a.thermoregulationShiftC.toStringAsFixed(1)}°C (Uyku/HRV)',
                    p: p,
                  ),
                if (a.personalOffset.abs() >= 0.5)
                  _ModelBadge(
                    label: 'Kişisel Eşik: ${(22 + a.personalOffset).toStringAsFixed(1)}°C',
                    p: p,
                  ),
                if (a.mlAdjustment.abs() >= 0.05)
                  _ModelBadge(
                    label:
                        'ML Düzeltme: ${a.mlAdjustment >= 0 ? '+' : ''}${a.mlAdjustment.toStringAsFixed(2)} PMV',
                    p: p,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              a.reason,
              style: TextStyle(fontSize: 12.5, color: p.textPrimary, height: 1.45),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),

      // 4) Risk ve dikkat edilecekler
      _riskCard(p, a),
      const SizedBox(height: 12),
      _attentionCard(p, a),
    ];
  }

  Widget _riskCard(AppPalette p, ComfortAdvice a) {
    Color color;
    IconData icon;
    switch (a.risk) {
      case RiskLevel.low:
        color = const Color(0xFF10B981);
        icon = Icons.verified_user_rounded;
        break;
      case RiskLevel.medium:
        color = const Color(0xFFF59E0B);
        icon = Icons.priority_high_rounded;
        break;
      case RiskLevel.high:
        color = const Color(0xFFEF4444);
        icon = Icons.warning_amber_rounded;
        break;
    }
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Risk Seviyesi',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        a.riskLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  a.riskMessage,
                  style: TextStyle(fontSize: 12.5, color: p.textPrimary, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _attentionCard(AppPalette p, ComfortAdvice a) {
    const amber = Color(0xFFF59E0B);
    return AppCard(
      color: amber.withValues(alpha: 0.08),
      borderColor: amber.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.tips_and_updates_rounded, color: amber, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Dikkat Edilmesi Gerekenler',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (a.tips.isEmpty)
            Text(
              'Şu an için özel bir uyarı yok. İyi günler!',
              style: TextStyle(fontSize: 12.5, color: p.textPrimary),
            )
          else
            for (final tip in a.tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•  ', style: TextStyle(color: amber, fontWeight: FontWeight.bold)),
                    Expanded(
                      child: Text(
                        tip,
                        style: TextStyle(fontSize: 12.5, color: p.textPrimary, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _DiurnalForecastCard extends StatelessWidget {
  final DiurnalThermalAnalysis diurnal;
  final List<HourlyWeatherPoint> hourly;
  final AppPalette p;

  const _DiurnalForecastCard({
    required this.diurnal,
    required this.hourly,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    final active = diurnal.requiresProactiveLayering;
    final accent = active ? const Color(0xFFF97316) : p.primary;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.schedule_rounded, color: accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '12 Saatlik Termal Seyir (ΔT)',
                      style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                    ),
                    Text(
                      diurnal.advisoryTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'ΔT ${diurnal.swingC.toStringAsFixed(1)}°C',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            diurnal.advisoryMessage,
            style: TextStyle(fontSize: 12, color: p.textPrimary, height: 1.4),
          ),
          if (hourly.isNotEmpty) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < hourly.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    _HourlyPill(point: hourly[i], p: p),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HourlyPill extends StatelessWidget {
  final HourlyWeatherPoint point;
  final AppPalette p;

  const _HourlyPill({required this.point, required this.p});

  @override
  Widget build(BuildContext context) {
    final hh = '${point.time.hour.toString().padLeft(2, '0')}:00';
    return Container(
      width: 64,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: p.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          Text(
            hh,
            style: TextStyle(fontSize: 10.5, color: p.textSecondary, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 5),
          Icon(point.icon, size: 18, color: p.primary),
          const SizedBox(height: 5),
          Text(
            '${point.feelsLike.round()}°',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: p.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _SimMetricCell extends StatelessWidget {
  final String label;
  final String value;
  final String? badge;
  final AppPalette p;

  const _SimMetricCell({
    required this.label,
    required this.value,
    this.badge,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5, color: p.textSecondary),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: p.textPrimary,
              ),
            ),
          ),
          if (badge != null) ...[
            const SizedBox(height: 2),
            Text(
              badge!,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: p.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroEnvItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _HeroEnvItem(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5, color: Colors.white.withValues(alpha: 0.80)),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModelBadge extends StatelessWidget {
  final String label;
  final AppPalette p;

  const _ModelBadge({required this.label, required this.p});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.primary.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: p.primary),
      ),
    );
  }
}

class _OutfitTile extends StatelessWidget {
  final OutfitItem item;
  final bool selected;
  final VoidCallback onTap;

  const _OutfitTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: selected ? p.background : p.background.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? p.primary.withValues(alpha: 0.45) : p.border,
          width: selected ? 1.3 : 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Opacity(
          opacity: selected ? 1.0 : 0.45,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: item.asset != null
                          ? Image.asset(
                              item.asset!,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stack) =>
                                  const Icon(Icons.checkroom, color: Colors.black45, size: 28),
                            )
                          : Text(item.emoji ?? '•', style: const TextStyle(fontSize: 28)),
                    ),
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: selected ? p.primary : p.textSecondary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          selected ? Icons.check_rounded : Icons.remove_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (item.clo > 0)
                  Text(
                    '${item.clo.toStringAsFixed(2)} clo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: p.primary,
                    ),
                  )
                else if (item.category.isNotEmpty)
                  Text(
                    item.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: p.primary,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.15,
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                    decoration: selected ? null : TextDecoration.lineThrough,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onGrant;

  const _ErrorBox({required this.message, required this.onRetry, this.onGrant});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      color: Colors.red.withValues(alpha: 0.10),
      borderColor: Colors.red.withValues(alpha: 0.35),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 36),
          const SizedBox(height: 8),
          Text(
            'Öneri için hava verisi alınamadı',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold, color: p.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
          if (onGrant != null)
            ElevatedButton.icon(
              onPressed: onGrant,
              icon: const Icon(Icons.location_on_outlined),
              label: const Text('Konum iznini ver'),
            )
          else
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tekrar Dene'),
            ),
        ],
      ),
    );
  }
}