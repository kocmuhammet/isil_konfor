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

class RecommendationsScreen extends ConsumerWidget {
  const RecommendationsScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(positionProvider);
    await ref.read(biometricsProvider.notifier).refreshNow();
    try {
      await ref.read(weatherProvider.future);
    } catch (_) {}
  }

  void _showInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Öneri nasıl üretiliyor?'),
        content: const SingleChildScrollView(
          child: Text(
            '1) Etkin sıcaklık: Hava servisinin hissedilen sıcaklığı (nem ve rüzgar etkisini içerir) '
            'kullanılır. Nabzınız yüksekse vücut ısı üretimi arttığı için etkin sıcaklık yükseltilir.\n\n'
            '2) Konfor skoru ve ML uyarlaması: 21.5 °C ideal kabul edilir (ASHRAE 55 PMV mantığı) ve '
            'verdiğiniz konfor geri bildirimleriyle eğitilen çevrimiçi regresyon modeli kişisel sapmayı ayarlar.\n\n'
            '3) Kıyafet: Etkin sıcaklık aralığına göre katman ve aksesuar seçilir.\n\n'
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
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final weatherAsync = ref.watch(weatherProvider);
    final bio = ref.watch(biometricsProvider);
    final stepsState = ref.watch(stepsProvider);
    final personalOffset = ref.watch(personalOffsetProvider);
    final mlModel = ref.watch(thermalMlProvider);
    final weather = weatherAsync.valueOrNull;

    final mlAdj = weather == null
        ? 0.0
        : mlModel.predictAdjustment(
            temperatureC: weather.temperature,
            humidity: weather.humidity,
            windSpeedMs: weather.windSpeed,
            heartRate: bio.heartRate,
            dailySteps: stepsState.steps,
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
            icon: Icon(Icons.info_outline, color: p.textPrimary),
            onPressed: () => _showInfo(context),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: p.primary,
          onRefresh: () => _refresh(ref),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
            children: [
              if (weatherAsync.hasError && !weatherAsync.isLoading)
                _ErrorBox(
                  message: friendlyError(weatherAsync.error),
                  onRetry: () => _refresh(ref),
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
                    heartRate: bio.heartRate,
                    personalOffset: personalOffset,
                    mlAdjustment: mlAdj,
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
    return [
      // 1) Konfor durumu
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: a.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: a.color.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: a.color, width: 6),
              ),
              child: Icon(a.icon, size: 46, color: a.color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Konfor Durumu', style: TextStyle(fontSize: 12, color: p.textSecondary)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: a.color.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Skor: ${a.score}/100',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: a.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      a.level,
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: a.color),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    a.summary,
                    style: TextStyle(fontSize: 12, color: p.textPrimary, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),

      // 2) Mevcut çevresel koşullar
      _sectionTitle('Mevcut Çevresel Koşullar', p),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, c) {
          final cols = c.maxWidth >= 420 ? 5 : 3;
          const gap = 8.0;
          final itemW = (c.maxWidth - gap * (cols - 1)) / cols;
          final items = <Widget>[
            _EnvItem(Icons.thermostat, Colors.teal, 'Sıcaklık', '${w.temperature.round()}°C'),
            _EnvItem(Icons.water_drop, Colors.blue, 'Nem', '%${w.humidity}'),
            _EnvItem(Icons.air, Colors.purpleAccent, 'Rüzgar', '${(w.windSpeed * 3.6).round()} km/sa'),
            _EnvItem(Icons.wb_sunny, Colors.orange, 'UV İndeksi', '${w.uvIndex.round()} (${w.uvLabel})'),
            _EnvItem(Icons.eco, Colors.green, 'Hava Kalitesi', w.aqiLabel),
          ];
          return Wrap(
            spacing: gap,
            runSpacing: 16,
            children: [for (final e in items) SizedBox(width: itemW, child: e)],
          );
        },
      ),
      const SizedBox(height: 24),

      // 3) Giyim önerisi
      _sectionTitle('Giyim Önerisi', p),
      const SizedBox(height: 4),
      Text(a.headline, style: TextStyle(fontSize: 13, color: p.textSecondary)),
      const SizedBox(height: 12),
      AdaptiveGrid(
        minItemWidth: 72,
        maxColumns: 4,
        spacing: 8,
        children: [for (final item in a.outfit) _OutfitTile(item: item)],
      ),
      const SizedBox(height: 16),
      AppCard(
        color: p.primarySoft,
        borderColor: p.primarySoft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.psychology_alt_outlined, color: p.primary),
                const SizedBox(width: 8),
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
            const SizedBox(height: 8),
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

  Widget _sectionTitle(String text, AppPalette p) => Text(
        text,
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: p.textPrimary),
      );

  Widget _riskCard(AppPalette p, ComfortAdvice a) {
    Color color;
    IconData icon;
    switch (a.risk) {
      case RiskLevel.low:
        color = const Color(0xFF2E7D32);
        icon = Icons.check;
        break;
      case RiskLevel.medium:
        color = const Color(0xFFEF6C00);
        icon = Icons.priority_high;
        break;
      case RiskLevel.high:
        color = const Color(0xFFC62828);
        icon = Icons.warning_amber_rounded;
        break;
    }
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Risk Seviyesi', style: TextStyle(fontSize: 12, color: p.textSecondary)),
                Text(
                  a.riskLabel,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  a.riskMessage,
                  style: TextStyle(fontSize: 12, color: p.textPrimary, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _attentionCard(AppPalette p, ComfortAdvice a) {
    const orange = Color(0xFFEF6C00);
    return AppCard(
      color: orange.withValues(alpha: 0.10),
      borderColor: orange.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.wb_sunny_outlined, color: orange),
              const SizedBox(width: 8),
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
          const SizedBox(height: 8),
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
                    Text('•  ', style: TextStyle(color: p.textPrimary)),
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

class _EnvItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _EnvItem(this.icon, this.color, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Icon(icon, color: color, size: 26),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: p.textSecondary),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: p.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _OutfitTile extends StatelessWidget {
  final OutfitItem item;

  const _OutfitTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: item.asset != null
                ? Image.asset(
                    item.asset!,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stack) =>
                        const Icon(Icons.checkroom, color: Colors.black45, size: 30),
                  )
                : Text(item.emoji ?? '•', style: const TextStyle(fontSize: 30)),
          ),
          const SizedBox(height: 6),
          Icon(Icons.check_circle, color: p.primary, size: 18),
          const SizedBox(height: 4),
          Text(
            item.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: p.textPrimary),
          ),
        ],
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