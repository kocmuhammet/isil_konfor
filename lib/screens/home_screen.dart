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
import '../services/feedback_service.dart';
import '../services/permission_flow.dart';
import '../utils/app_theme.dart';
import '../utils/error_messages.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';
import '../widgets/data_card.dart';
import 'feedback_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(positionProvider);
    await ref.read(biometricsProvider.notifier).refreshNow();
    if (ref.read(biometricsProvider).connected) {
      await ref.read(stepsProvider.notifier).syncWithHealthConnect();
    }
    try {
      await ref.read(weatherProvider.future);
    } catch (_) {}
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
    final weatherAsync = ref.watch(weatherProvider);
    final locationAsync = ref.watch(locationNameProvider);
    final themeMode = ref.watch(themeModeProvider);
    final profileName = ref.watch(userStreamProvider).valueOrNull?.name;
    final personalOffset = ref.watch(personalOffsetProvider);
    final mlModel = ref.watch(thermalMlProvider);

    final weather = weatherAsync.valueOrNull;
    final isLoading = weatherAsync.isLoading;
    final aqi = weather?.aqi;

    // Saat bağlı değilse tüm değerler 0; bağlıysa gerçek saat verileri
    final effectiveHr = bio.connected ? bio.heartRate : 0;
    final effectiveTemp = bio.connected ? bio.bodyTemp : 0.0;
    final effectiveStress = bio.connected ? bio.stress : 0;
    final effectiveSteps = bio.connected ? bio.steps : 0;
    final effectiveCalories = bio.connected ? bio.activeCalories.round() : 0;
    final effectiveActiveMin = bio.connected ? bio.activeMinutes : 0;
    final effectiveSleep = bio.connected ? bio.sleepHours : 0.0;

    final evalHr = (bio.connected && bio.heartRate > 0) ? bio.heartRate : 72;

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

                // Sağlık verileri başlığı ve Akıllı Saat Bağla butonu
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
                      onTap: !bio.connected
                          ? () async {
                              final ok =
                                  await ref.read(biometricsProvider.notifier).connectWatch();
                              if (ok) {
                                await ref.read(stepsProvider.notifier).syncWithHealthConnect();
                              }
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'Akıllı saat bağlandı; Health Connect verileri çekiliyor.'
                                        : 'Health Connect izni verilmedi; tüm saat verileri 0 olarak kalacak.',
                                  ),
                                ),
                              );
                            }
                          : () => ref.read(biometricsProvider.notifier).refreshNow(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: !bio.connected
                              ? p.primary
                              : Colors.green.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              !bio.connected ? Icons.watch : Icons.check_circle_outline,
                              size: 14,
                              color: !bio.connected ? Colors.white : Colors.green.shade700,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              !bio.connected ? 'Akıllı Saat Bağla' : 'Saat Bağlı',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: !bio.connected ? Colors.white : Colors.green.shade700,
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
                      value: '$effectiveHr',
                      unit: 'bpm',
                      icon: Icons.favorite,
                      iconColor: Colors.redAccent,
                    ),
                    DataCard(
                      title: 'Vücut Sıcaklığı',
                      value: effectiveTemp.toStringAsFixed(1),
                      unit: '°C (tahmini)',
                      icon: Icons.device_thermostat,
                      iconColor: Colors.blueAccent,
                    ),
                    DataCard(
                      title: 'Stres Seviyesi',
                      value: '$effectiveStress',
                      unit: (bio.connected && effectiveStress > 0)
                          ? '/100 (${bio.stressLabel})'
                          : '/100',
                      icon: Icons.sentiment_satisfied_alt,
                      iconColor: Colors.teal,
                    ),
                    DataCard(
                      title: 'Adım Sayısı (bugün)',
                      value: _formatSteps(effectiveSteps),
                      unit: 'adım',
                      icon: Icons.directions_walk,
                      iconColor: Colors.orange,
                    ),
                    DataCard(
                      title: 'Aktif Kalori',
                      value: '$effectiveCalories',
                      unit: 'kcal',
                      icon: Icons.local_fire_department,
                      iconColor: Colors.deepOrange,
                    ),
                    DataCard(
                      title: 'Aktif Süre',
                      value: '$effectiveActiveMin',
                      unit: 'dk',
                      icon: Icons.timer_outlined,
                      iconColor: Colors.teal,
                    ),
                    DataCard(
                      title: 'Uyku Süresi',
                      value: effectiveSleep.toStringAsFixed(1),
                      unit: 'saat',
                      icon: Icons.bedtime_outlined,
                      iconColor: Colors.indigo,
                    ),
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
                      heartRate: evalHr,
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
              Icon(w.icon, color: Colors.white.withValues(alpha: 0.9), size: 64),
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
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 11),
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
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 10),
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
    final message = friendlyError(error);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.red.withValues(alpha: 0.35)),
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
        color: a.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: a.color.withValues(alpha: 0.25)),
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
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(o.$2, style: const TextStyle(fontSize: 26)),
                            const SizedBox(height: 3),
                            Text(
                              o.$3,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                height: 1.15,
                                color: p.textPrimary,
                              ),
                            ),
                          ],
                        ),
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

class _RefreshButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onPressed;

  const _RefreshButton({required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Yenile',
      child: Material(
        color: Colors.white.withValues(alpha: 0.25),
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