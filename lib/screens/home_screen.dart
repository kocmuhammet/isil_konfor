import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/weather_model.dart';
import '../providers/feedback_provider.dart';
import '../providers/health_provider.dart';
import '../providers/location_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import '../providers/thermal_ml_provider.dart';
import '../providers/user_provider.dart';
import '../providers/weather_provider.dart';
import '../services/comfort_service.dart';
import '../services/permission_flow.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';
import '../widgets/data_card.dart';
import 'feedback_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Konumu, hava durumunu ve sağlık/adım kaynaklarını yeniler.
  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(positionProvider);
    await ref.read(stepsProvider.notifier).syncWithHealthConnect();
    await ref.read(biometricsProvider.notifier).refreshNow();
    try {
      await ref.read(weatherProvider.future);
    } catch (_) {
      // Hata, ekrandaki hata kartında gösterilir.
    }
  }

  String _greeting(String? profileName) {
    final fromProfile = profileName?.trim() ?? '';
    final name = fromProfile.isNotEmpty
        ? fromProfile
        : (FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '');
    if (name.isEmpty) return 'Merhaba 👋';
    return 'Merhaba, ${name.split(' ').first} 👋';
  }

  String _formatSteps(int n) {
    final s = n.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write('.');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final bio = ref.watch(biometricsProvider);
    final stepsState = ref.watch(stepsProvider);
    final weatherAsync = ref.watch(weatherProvider);
    final locationAsync = ref.watch(locationNameProvider);
    final themeMode = ref.watch(themeModeProvider);
    final profileName = ref.watch(userStreamProvider).valueOrNull?.name;
    final personalOffset = ref.watch(personalOffsetProvider);
    final mlModel = ref.watch(thermalMlProvider);

    final weather = weatherAsync.valueOrNull;
    final isLoading = weatherAsync.isLoading;
    final aqi = weather?.aqi;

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
      body: SafeArea(
        child: RefreshIndicator(
          color: p.primary,
          onRefresh: () => _refresh(ref),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Üst başlık
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greeting(profileName),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: p.textPrimary,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(Icons.location_on, size: 14, color: p.primary),
                              const SizedBox(width: 4),
                              Expanded(child: _buildLocationText(locationAsync, p)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Geçici tema anahtarı (Ayarlar ekranı gelince oraya taşınacak)
                    IconButton(
                      tooltip: 'Tema',
                      onPressed: () => ref.read(themeModeProvider.notifier).cycle(),
                      icon: Icon(_themeIcon(themeMode), color: p.textPrimary),
                    ),
                    Icon(Icons.notifications_none, color: p.textPrimary),
                  ],
                ),
                const SizedBox(height: 20),

                // Dış hava durumu kartı
                if (weatherAsync.hasError && !isLoading)
                  _buildErrorCard(
                    weatherAsync.error,
                    () => _refresh(ref),
                    p,
                    onGrant: weatherAsync.error is LocationPermissionException
                        ? () => requestLocationPermission(ref)
                        : null,
                  )
                else if (weather == null)
                  SizedBox(
                    height: 180,
                    child: Center(child: CircularProgressIndicator(color: p.primary)),
                  )
                else
                  _buildWeatherCard(weather, isLoading, () => _refresh(ref)),
                const SizedBox(height: 24),

                // Sağlık verileri
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Sağlık Verileriniz',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: bio.simulated
                          ? () async {
                              final ok = await ref.read(biometricsProvider.notifier).connectWatch();
                              await ref.read(stepsProvider.notifier).syncWithHealthConnect();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'Health Connect bağlandı; saat verileri kontrol edildi.'
                                        : 'Saat verisi bulunamadı; telefon sensörü / simülasyon modu aktif.',
                                  ),
                                ),
                              );
                            }
                          : () => ref.read(biometricsProvider.notifier).refreshNow(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: bio.simulated ? p.primarySoft : Colors.green.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              bio.simulated ? Icons.watch_outlined : Icons.check_circle_outline,
                              size: 13,
                              color: bio.simulated ? p.primary : Colors.green.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              bio.simulated ? 'Saat bağla / Telefon' : 'Redmi Watch 5 Lite',
                              style: TextStyle(
                                fontSize: 11,
                                color: bio.simulated ? p.primary : Colors.green.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AdaptiveGrid(
                  children: [
                    DataCard(
                      title: 'Kalp Atış Hızı',
                      value: '${bio.heartRate}',
                      unit: 'bpm',
                      icon: Icons.favorite,
                      iconColor: Colors.redAccent,
                    ),
                    DataCard(
                      title: 'Vücut Sıcaklığı',
                      value: bio.bodyTemp.toStringAsFixed(1),
                      unit: '°C (tahmini)',
                      icon: Icons.device_thermostat,
                      iconColor: Colors.blueAccent,
                    ),
                    DataCard(
                      title: 'HRV',
                      value: '${bio.hrv}',
                      unit: 'ms',
                      icon: Icons.monitor_heart,
                      iconColor: Colors.green,
                    ),
                    _buildStepsCard(ref, stepsState),
                  ],
                ),
                const SizedBox(height: 24),

                // Çevresel veriler (canlı)
                Text(
                  'Çevresel Veriler',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                AdaptiveGrid(
                  children: [
                    DataCard(
                      title: 'Hava Kalitesi',
                      value: weather?.aqiLabel ?? '--',
                      unit: aqi != null ? 'AQI $aqi' : '',
                      icon: Icons.eco,
                      iconColor: _aqiColor(aqi),
                    ),
                    DataCard(
                      title: 'Nem Oranı',
                      value: weather != null ? '%${weather.humidity}' : '--',
                      icon: Icons.water_drop,
                      iconColor: Colors.blue,
                    ),
                    DataCard(
                      title: 'Rüzgar Hızı',
                      value: weather != null ? '${(weather.windSpeed * 3.6).round()}' : '--',
                      unit: 'km/sa',
                      icon: Icons.air,
                      iconColor: Colors.purpleAccent,
                    ),
                    DataCard(
                      title: 'Basınç',
                      value: weather != null ? '${weather.pressure.round()}' : '--',
                      unit: 'hPa',
                      icon: Icons.compress,
                      iconColor: Colors.brown,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Konfor analizi ve giyim önerisi
                if (weather != null)
                  _buildComfortCard(
                    ComfortService.evaluate(
                      weather,
                      heartRate: bio.heartRate,
                      personalOffset: personalOffset,
                      mlAdjustment: mlAdj,
                    ),
                    p,
                  ),
                const SizedBox(height: 16),
                _buildFeedbackCard(context, ref, p, weather != null),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------
  // Yardımcılar
  // ---------------------------------------------------------------

  IconData _themeIcon(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return Icons.light_mode_outlined;
      case ThemeMode.dark:
        return Icons.dark_mode_outlined;
      case ThemeMode.system:
        return Icons.brightness_auto_outlined;
    }
  }

  Widget _buildStepsCard(WidgetRef ref, StepsState s) {
    switch (s.status) {
      case StepsStatus.permissionDenied:
        return DataCard(
          title: 'Adım Sayısı',
          value: '--',
          unit: 'izin ver',
          icon: Icons.directions_walk,
          iconColor: Colors.orange,
          onTap: () => ref.read(stepsProvider.notifier).requestAgain(),
        );
      case StepsStatus.unavailable:
        return const DataCard(
          title: 'Adım Sayısı',
          value: '--',
          unit: 'sensör yok',
          icon: Icons.directions_walk,
          iconColor: Colors.orange,
        );
      case StepsStatus.starting:
      case StepsStatus.active:
        return DataCard(
          title: 'Adım Sayısı (bugün)',
          value: _formatSteps(s.steps),
          unit: s.status == StepsStatus.starting ? 'sensör bekleniyor' : 'adım',
          icon: Icons.directions_walk,
          iconColor: Colors.orange,
        );
    }
  }

  Widget _buildLocationText(AsyncValue<String> locationAsync, AppPalette p) {
    final style = TextStyle(color: p.textSecondary, fontSize: 14);
    return locationAsync.when(
      data: (name) => Text(name, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
      loading: () => Text('Konum aranıyor...', style: style),
      error: (err, stack) => Text('Konum bulunamadı', style: style),
    );
  }

  Widget _buildWeatherCard(WeatherModel w, bool isLoading, VoidCallback onRefresh) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.teal.shade400, Colors.teal.shade200],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Dış Hava Durumu (Canlı)',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
              _RefreshButton(loading: isLoading, onPressed: onRefresh),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${w.temperature.round()}°C',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      w.description,
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
              Icon(w.icon, color: Colors.white.withOpacity(0.9), size: 64),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _weatherDetail(Icons.thermostat, 'Hissedilen', '${w.feelsLike.round()}°C'),
              _weatherDetail(Icons.water_drop, 'Nem', '%${w.humidity}'),
              _weatherDetail(Icons.air, 'Rüzgar', '${(w.windSpeed * 3.6).round()} km/sa'),
              _weatherDetail(Icons.wb_sunny, 'UV İndeksi', '${w.uvIndex.round()} (${w.uvLabel})'),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Son güncelleme: ${_formatTime(w.updatedAt)}',
            style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _weatherDetail(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 10),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(
    Object? error,
    VoidCallback onRetry,
    AppPalette p, {
    VoidCallback? onGrant,
  }) {
    final message = (error ?? 'Bilinmeyen hata').toString().replaceFirst('Exception: ', '');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.red.withOpacity(0.35)),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 36),
          const SizedBox(height: 8),
          const Text(
            'Hava durumu alınamadı',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 8),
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

  Widget _buildComfortCard(ComfortAdvice a, AppPalette p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: a.color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: a.color.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: a.color, shape: BoxShape.circle),
                child: Icon(a.icon, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${a.level} · Konfor skoru ${a.score}/100',
                      style: TextStyle(fontWeight: FontWeight.bold, color: p.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Isıl his: ${a.sensation}',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            a.headline,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: p.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            a.detail,
            style: TextStyle(fontSize: 12, color: p.textSecondary, height: 1.4),
          ),
          if (a.tips.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: a.tips
                  .map(
                    (tip) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(tip, style: TextStyle(fontSize: 11, color: p.textPrimary)),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  /// "Kişisel Konfor Durumu": tek dokunuşla geri bildirim (PDF Ek-3).
  Widget _buildFeedbackCard(BuildContext context, WidgetRef ref, AppPalette p, bool enabled) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kişisel Konfor Durumu',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: p.textPrimary),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FeedbackScreen()),
                ),
                child: const Text('Ayrıntılı form'),
              ),
            ],
          ),
          Text(
            'Şu an nasıl hissediyorsun? Cevapların önerileri sana göre ayarlar.',
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
          const SizedBox(height: 12),
          AdaptiveGrid(
            minItemWidth: 90,
            maxColumns: 5,
            spacing: 8,
            children: [
              for (final o in feedbackOptions)
                Material(
                  color: p.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: p.border),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: !enabled
                        ? null
                        : () async {
                            final ok = await submitFeedback(
                              ref,
                              vote: o.$1,
                              activity: 'Belirtilmedi',
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok ? 'Geri bildirim kaydedildi: ${o.$3}' : 'Hava verisi henüz yok.',
                                ),
                              ),
                            );
                          },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(o.$2, style: const TextStyle(fontSize: 26)),
                          const SizedBox(height: 4),
                          Text(
                            o.$3,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10.5, color: p.textPrimary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Color _aqiColor(int? aqi) {
    if (aqi == null) return Colors.grey;
    if (aqi <= 40) return Colors.green;
    if (aqi <= 60) return Colors.orange;
    return Colors.red;
  }

  String _formatTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

/// Hava durumu kartının sağ üstündeki yuvarlak yenileme butonu.
class _RefreshButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onPressed;

  const _RefreshButton({required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Yenile',
      child: Material(
        color: Colors.white.withOpacity(0.25),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: loading ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.refresh, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}