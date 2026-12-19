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
import 'feedback_screen.dart';
import 'notification_settings_screen.dart';

/// Ana sayfadaki hızlı oy kutuları için kısa etiketler (dar kutuya sığsın).
/// Kaydedilen oy ve bildirim mesajı yine tam etiketi (feedbackOptions) kullanır.
String _quickVoteLabel(int vote) {
  switch (vote) {
    case -2:
      return 'Çok\nÜşüdüm';
    case -1:
      return 'Serin';
    case 0:
      return 'Rahat';
    case 1:
      return 'Sıcak';
    case 2:
      return 'Terledim';
    default:
      return feedbackVoteLabel(vote);
  }
}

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

    final effectiveHr = bio.connected ? bio.heartRate : 0;
    final effectiveHrv = bio.connected ? bio.hrv : 0;
    final effectiveTemp = bio.connected ? bio.bodyTemp : 0.0;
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

    final advice = weather == null
        ? null
        : ComfortService.evaluate(
            weather,
            heartRate: evalHr,
            personalOffset: personalOffset,
            mlAdjustment: mlAdj,
            hrv: effectiveHrv,
            sleepHours: effectiveSleep,
          );

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: p.primary,
          onRefresh: () => _refresh(ref),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1) Üst başlık ve konum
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
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Icons.location_on_rounded, size: 14, color: p.primary),
                              const SizedBox(width: 4),
                              Expanded(child: _buildLocationText(locationAsync, p)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _HeaderIconButton(
                      tooltip: 'Tema değiştir',
                      icon: _themeIcon(themeMode),
                      onTap: () => ref.read(themeModeProvider.notifier).cycle(),
                    ),
                    const SizedBox(width: 8),
                    _HeaderIconButton(
                      tooltip: 'Bildirim ayarları',
                      icon: Icons.notifications_none_rounded,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2) Gradyan Termal Hero Alanı (Hava + Bütünleşik Konfor Rozeti)
                if (weatherAsync.hasError && !isLoading)
                  _buildErrorCard(
                    weatherAsync.error,
                    () => _refresh(ref),
                    p,
                    onGrant: weatherAsync.error is LocationPermissionException
                        ? () => requestLocationPermission(ref)
                        : null,
                  )
                else if (weather == null || advice == null)
                  SizedBox(
                    height: 210,
                    child: Center(child: CircularProgressIndicator(color: p.primary)),
                  )
                else ...[
                  _buildThermalHeroCard(weather, advice, isLoading, () => _refresh(ref)),
                  const SizedBox(height: 16),

                  // 3) Doğrudan Kombin Kartı (Ana Ekranda Görsel Kıyafet Önerisi + Proaktif ΔT Uyarısı)
                  _buildOutfitShowcaseCard(advice, p),
                ],
                const SizedBox(height: 16),

                // 4) Birleşik Saat & Aktivite Kartı
                _buildWatchActivityCard(
                  context: context,
                  ref: ref,
                  p: p,
                  connected: bio.connected,
                  heartRate: effectiveHr,
                  steps: effectiveSteps,
                  bodyTemp: effectiveTemp,
                  calories: effectiveCalories,
                  activeMin: effectiveActiveMin,
                  sleepHours: effectiveSleep,
                ),
                const SizedBox(height: 16),

                // 5) Hızlı Durum Kartı (Tek Dokunuşla Geri Bildirim)
                _buildQuickFeedbackCard(context, ref, p, weather != null),
                const SizedBox(height: 12),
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
        return Icons.light_mode_rounded;
      case ThemeMode.dark:
        return Icons.dark_mode_rounded;
      case ThemeMode.system:
        return Icons.brightness_auto_rounded;
    }
  }

  Widget _buildLocationText(AsyncValue<String> locationAsync, AppPalette p) {
    final style = TextStyle(color: p.textSecondary, fontSize: 13);
    return locationAsync.when(
      data: (name) => Text(name, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
      loading: () => Text('Konum aranıyor...', style: style),
      error: (err, stack) => Text('Konum bulunamadı', style: style),
    );
  }

  /// Hissedilen sıcaklığa göre renk değiştiren gradyan hero kartı.
  Widget _buildThermalHeroCard(
    WeatherModel w,
    ComfortAdvice advice,
    bool isLoading,
    VoidCallback onRefresh,
  ) {
    final shadowColor = AppTheme.thermalShadowColor(w.feelsLike);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.thermalGradient(w.feelsLike),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.28),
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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sensors, color: Colors.white, size: 13),
                    const SizedBox(width: 5),
                    Text(
                      'Canlı · ${_formatTime(w.updatedAt)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              _RefreshButton(loading: isLoading, onPressed: onRefresh),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${w.temperature.round()}°',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 52,
                            height: 1.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Hissedilen ${w.feelsLike.round()}°C',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      w.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(w.icon, color: Colors.white.withValues(alpha: 0.92), size: 60),
            ],
          ),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(advice.icon, color: advice.color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Konfor: ${advice.level}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Isıl his: ${advice.sensation}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '${advice.score}/100',
                    style: TextStyle(
                      color: shadowColor,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              _heroStat(Icons.water_drop_rounded, 'Nem', '%${w.humidity}'),
              _heroStat(Icons.air_rounded, 'Rüzgar', '${(w.windSpeed * 3.6).round()} km/s'),
              _heroStat(Icons.wb_sunny_rounded, 'UV', '${w.uvIndex.round()} (${w.uvLabel})'),
              _heroStat(Icons.eco_rounded, 'Hava', w.aqiLabel),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroStat(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 17),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 10),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Doğrudan Ana Sayfa'da görsel kıyafet parçalarını gösteren kombin kartı.
  Widget _buildOutfitShowcaseCard(ComfortAdvice advice, AppPalette p) {
    final diurnal = advice.diurnal;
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
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.checkroom_rounded, color: p.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bugün Ne Giysem?',
                      style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                    ),
                    Text(
                      advice.headline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${advice.totalClo.toStringAsFixed(2)} clo',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: p.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Tüm öneriler kaydırma gerektirmeden görünsün: satır başına 3
          // eşit genişlikte kutu, fazlası alt satıra geçer.
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 8.0;
              const perRow = 3;
              final tileW = (constraints.maxWidth - gap * (perRow - 1)) / perRow;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final item in advice.outfit)
                    SizedBox(
                      width: tileW,
                      child: _HomeOutfitTile(item: item, p: p),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Text(
            advice.detail,
            style: TextStyle(fontSize: 12, color: p.textSecondary, height: 1.4),
          ),

          // Proaktif gün içi ΔT katmanlama uyarısı
          if (diurnal != null && diurnal.requiresProactiveLayering) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF97316).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFF97316).withValues(alpha: 0.28),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.layers_rounded,
                    size: 18,
                    color: Color(0xFFEA580C),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      diurnal.advisoryMessage,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: p.textPrimary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (advice.tips.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: advice.tips
                  .where((t) => diurnal == null || t != diurnal.advisoryMessage)
                  .map(
                    (tip) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: p.primarySoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        tip,
                        style: TextStyle(
                          fontSize: 11,
                          color: p.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  /// Akıllı saat bağlantısı, nabız, adım ve diğer biyometrik verileri tek kartta toplar.
  Widget _buildWatchActivityCard({
    required BuildContext context,
    required WidgetRef ref,
    required AppPalette p,
    required bool connected,
    required int heartRate,
    required int steps,
    required double bodyTemp,
    required int calories,
    required int activeMin,
    required double sleepHours,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.watch_rounded, color: p.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Saat & Aktivite',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                    color: p.textPrimary,
                  ),
                ),
              ),
              if (!connected)
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () async {
                    final ok = await ref.read(biometricsProvider.notifier).connectWatch();
                    if (ok) {
                      await ref.read(stepsProvider.notifier).syncWithHealthConnect();
                    }
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Akıllı saat bağlandı; Health Connect verileri çekiliyor.'
                              : 'Health Connect izni verilmedi; saat verileri 0 kalacak.',
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: p.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.link_rounded, size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'Saati Bağla',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 8, color: Color(0xFF10B981)),
                      SizedBox(width: 5),
                      Text(
                        'Saat Bağlı',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF059669),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () async {
                    await ref.read(biometricsProvider.notifier).refreshNow();
                    await ref.read(stepsProvider.notifier).syncWithHealthConnect();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: p.background,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.border),
                    ),
                    child: Icon(Icons.sync_rounded, size: 16, color: p.textPrimary),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _PrimaryMetricBox(
                  icon: Icons.favorite_rounded,
                  iconColor: const Color(0xFFEF4444),
                  label: 'Kalp Atış Hızı',
                  value: heartRate > 0 ? '$heartRate' : '—',
                  unit: 'bpm',
                  p: p,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PrimaryMetricBox(
                  icon: Icons.directions_walk_rounded,
                  iconColor: const Color(0xFFF97316),
                  label: 'Bugünkü Adım',
                  value: _formatSteps(steps),
                  unit: 'adım',
                  p: p,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: p.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                _MiniBiometricItem(
                  icon: Icons.thermostat_rounded,
                  color: const Color(0xFF3B82F6),
                  label: 'Vücut Isısı',
                  value: '${bodyTemp.toStringAsFixed(1)}°',
                  p: p,
                ),
                _MiniBiometricItem(
                  icon: Icons.local_fire_department_rounded,
                  color: const Color(0xFFEA580C),
                  label: 'Kalori',
                  value: '$calories kcal',
                  p: p,
                ),
                _MiniBiometricItem(
                  icon: Icons.timer_rounded,
                  color: const Color(0xFF0D9488),
                  label: 'Aktif',
                  value: '$activeMin dk',
                  p: p,
                ),
                _MiniBiometricItem(
                  icon: Icons.bedtime_rounded,
                  color: const Color(0xFF6366F1),
                  label: 'Uyku',
                  value: '${sleepHours.toStringAsFixed(1)} sa',
                  p: p,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Hızlı termal his geri bildirim kartı.
  Widget _buildQuickFeedbackCard(
    BuildContext context,
    WidgetRef ref,
    AppPalette p,
    bool enabled,
  ) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Şu An Nasıl Hissediyorsun?',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tek dokunuşla bildir, modelin seni tanısın.',
                      style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FeedbackScreen()),
                ),
                child: const Text('Detaylı form'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (int i = 0; i < feedbackOptions.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Material(
                    color: p.background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: p.border),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: !enabled
                          ? null
                          : () async {
                              final opt = feedbackOptions[i];
                              final indoor = await askFeedbackPlace(context);
                              if (indoor == null) return; // kullanıcı vazgeçti
                              final ok = await submitFeedback(
                                ref,
                                vote: opt.$1,
                                activity: 'Belirtilmedi',
                                indoor: indoor,
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'Geri bildirim kaydedildi: ${opt.$3}'
                                        : 'Hava verisi henüz alınamadı.',
                                  ),
                                ),
                              );
                            },
                      // Sabit yükseklik + sabit yazı boyutu: beş kutu da aynı
                      // ölçüde, yazılar orantılı görünür (FittedBox kaldırıldı).
                      child: SizedBox(
                        height: 84,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
                          child: Column(
                            children: [
                              SizedBox(
                                height: 30,
                                child: Center(
                                  child: Text(
                                    feedbackOptions[i].$2,
                                    style: const TextStyle(fontSize: 24),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Expanded(
                                child: Center(
                                  child: Text(
                                    _quickVoteLabel(feedbackOptions[i].$1),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      height: 1.1,
                                      fontWeight: FontWeight.w600,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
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
        borderRadius: BorderRadius.circular(24),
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

  String _formatTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _HeaderIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.card,
        shape: CircleBorder(side: BorderSide(color: p.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, size: 20, color: p.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _HomeOutfitTile extends StatelessWidget {
  final OutfitItem item;
  final AppPalette p;

  const _HomeOutfitTile({required this.item, required this.p});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 124,
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
      decoration: BoxDecoration(
        color: p.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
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
                        const Icon(Icons.checkroom, color: Colors.black45, size: 26),
                  )
                : Text(item.emoji ?? '•', style: const TextStyle(fontSize: 26)),
          ),
          const SizedBox(height: 6),
          Text(
            item.category.isNotEmpty ? item.category : ' ',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: p.primary,
            ),
          ),
          const SizedBox(height: 2),
          // Etiket alanı her kutuda aynı yükseklikte (2 satır) — kutular hizalı kalır.
          Expanded(
            child: Center(
              child: Text(
                item.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.15,
                  fontWeight: FontWeight.w500,
                  color: p.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryMetricBox extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String unit;
  final AppPalette p;

  const _PrimaryMetricBox({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.unit,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: iconColor.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 11, color: p.textSecondary)),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        value,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        unit,
                        style: TextStyle(fontSize: 11, color: p.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBiometricItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final AppPalette p;

  const _MiniBiometricItem({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5, color: p.textSecondary),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: p.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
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
        color: Colors.white.withValues(alpha: 0.22),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: loading ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
          ),
        ),
      ),
    );
  }
}