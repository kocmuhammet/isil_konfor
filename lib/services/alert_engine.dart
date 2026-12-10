import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/feedback_provider.dart';
import '../providers/health_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import '../providers/thermal_ml_provider.dart';
import '../providers/weather_provider.dart';
import 'comfort_service.dart';
import 'notification_service.dart';

/// Uygulama çalışırken (ön/arka plan) hava, konfor riski ve nabız verisini izleyip
/// gerektiğinde uyarı bildirimi gönderir. Aynı uyarı, bekleme süresi dolmadan
/// tekrar gönderilmez.
class AlertEngine {
  AlertEngine(this._ref) {
    _first = Timer(const Duration(seconds: 25), check);
    _timer = Timer.periodic(const Duration(minutes: 3), (_) => check());
  }

  final Ref _ref;
  Timer? _first;
  late final Timer _timer;

  Future<void> _send({
    required String key,
    required int id,
    required String title,
    required String body,
    required int gapHours,
    String payload = 'recommendations',
  }) async {
    final prefs = _ref.read(sharedPreferencesProvider);
    final storeKey = 'alert_last_$key';
    final last = prefs.getInt(storeKey) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - last < gapHours * 3600 * 1000) return;

    final shown = await NotificationService.instance.show(
      id: id,
      title: title,
      body: body,
      channel: NotificationService.alertChannel,
      payload: payload,
    );
    if (shown) await prefs.setInt(storeKey, now);
  }

  Future<void> check() async {
    final weather = _ref.read(weatherProvider).valueOrNull;
    final bio = _ref.read(biometricsProvider);
    final steps = _ref.read(stepsProvider).steps;

    if (weather != null && _ref.read(notifExtremeProvider)) {
      final mlAdj = _ref.read(thermalMlProvider).predictAdjustment(
            temperatureC: weather.temperature,
            humidity: weather.humidity,
            windSpeedMs: weather.windSpeed,
            heartRate: bio.heartRate,
            dailySteps: steps,
          );
      final advice = ComfortService.evaluate(
        weather,
        heartRate: bio.heartRate,
        personalOffset: _ref.read(personalOffsetProvider),
        mlAdjustment: mlAdj,
      );

      final feels = weather.feelsLike.round();
      if (weather.feelsLike >= 33) {
        await _send(
          key: 'heat',
          id: 201,
          title: 'Aşırı sıcak uyarısı',
          body: 'Hissedilen sıcaklık $feels°C. Açık renk, hafif giyin; bol su iç, öğle sıcağından kaçın.',
          gapHours: 6,
        );
      }
      if (weather.feelsLike <= 0) {
        await _send(
          key: 'cold',
          id: 202,
          title: 'Soğuk hava uyarısı',
          body: 'Hissedilen sıcaklık $feels°C. Kalın mont, bere ve eldiven almayı unutma.',
          gapHours: 6,
        );
      }
      if (weather.uvIndex >= 8) {
        await _send(
          key: 'uv',
          id: 203,
          title: 'Yüksek UV uyarısı',
          body: 'UV indeksi ${weather.uvIndex.round()}. Güneş kremi, şapka ve gözlük kullan.',
          gapHours: 6,
        );
      }
      final aqi = weather.aqi;
      if (aqi != null && aqi > 80) {
        await _send(
          key: 'air',
          id: 204,
          title: 'Hava kalitesi kötü',
          body: 'Hava kalitesi indeksi $aqi. Açık havada uzun süre kalmamaya çalış.',
          gapHours: 6,
        );
      }
      if (weather.isRainy) {
        await _send(
          key: 'rain',
          id: 205,
          title: 'Yağış var',
          body: 'Şemsiye veya yağmurluk almayı unutma.',
          gapHours: 4,
        );
      }
      if (advice.risk == RiskLevel.high) {
        await _send(
          key: 'thermal_high',
          id: 206,
          title: 'Isıl Konfor Uyarısı: ${advice.level}',
          body: '${advice.headline}. ${advice.riskMessage}',
          gapHours: 4,
        );
      }
    }

    if (_ref.read(notifHealthProvider) && bio.heartRate >= 120) {
      await _send(
        key: 'hr',
        id: 210,
        title: 'Nabzın yüksek',
        body: 'Nabzın ${bio.heartRate} bpm. Biraz dinlen ve su iç.',
        gapHours: 2,
      );
    }
  }

  void dispose() {
    _first?.cancel();
    _timer.cancel();
  }
}

final alertEngineProvider = Provider<AlertEngine>((ref) {
  final engine = AlertEngine(ref);
  ref.onDispose(engine.dispose);
  return engine;
});
