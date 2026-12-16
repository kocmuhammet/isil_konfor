import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/weather_model.dart';
import '../providers/feedback_provider.dart';
import '../providers/health_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import '../providers/thermal_ml_provider.dart';
import '../providers/weather_provider.dart';
import 'comfort_service.dart';
import 'notification_service.dart';

/// Uyarı motoru metrikleri anlık görüntüsü.
class AlertEngineMetrics {
  const AlertEngineMetrics({
    required this.sentCount,
    required this.suppressedByCooldownCount,
    required this.suppressedByPermissionCount,
    required this.byAlertKeySent,
    required this.lastSentAtIso,
  });

  final int sentCount;
  final int suppressedByCooldownCount;
  final int suppressedByPermissionCount;
  final Map<String, int> byAlertKeySent;
  final String? lastSentAtIso;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'sentCount': sentCount,
        'suppressedByCooldownCount': suppressedByCooldownCount,
        'suppressedByPermissionCount': suppressedByPermissionCount,
        'byAlertKeySent': byAlertKeySent,
        'lastSentAtIso': lastSentAtIso,
      };
}

/// Uygulama çalışırken hava, konfor riski ve nabız verisini izleyip
/// gerektiğinde tekil uyarı bildirimi gönderir.
class AlertEngine {
  AlertEngine(this._ref) {
    // Uygulama açılır açılmaz bildirim yağmurunu önlemek için ilk kontrol 2 dk sonra başlar.
    _first = Timer(const Duration(minutes: 2), check);
    _timer = Timer.periodic(const Duration(minutes: 5), (_) => check());
  }

  final Ref _ref;
  Timer? _first;
  late final Timer _timer;

  static const String _kSentCount = 'alert_metric_sent_count';
  static const String _kCooldownCount = 'alert_metric_cooldown_count';
  static const String _kPermissionBlockedCount = 'alert_metric_perm_blocked_count';
  static const String _kLastSentAt = 'alert_metric_last_sent_at';
  static const String _kLastGlobalAlertMs = 'alert_last_global_ms';
  static const String _kKeyPrefix = 'alert_metric_key_';

  Future<void> _recordSent(String key) async {
    final prefs = _ref.read(sharedPreferencesProvider);
    final total = (prefs.getInt(_kSentCount) ?? 0) + 1;
    final k = '$_kKeyPrefix$key';
    final keyCount = (prefs.getInt(k) ?? 0) + 1;
    await prefs.setInt(_kSentCount, total);
    await prefs.setInt(k, keyCount);
    await prefs.setString(_kLastSentAt, DateTime.now().toIso8601String());
  }

  Future<void> _recordCooldown() async {
    final prefs = _ref.read(sharedPreferencesProvider);
    final total = (prefs.getInt(_kCooldownCount) ?? 0) + 1;
    await prefs.setInt(_kCooldownCount, total);
  }

  Future<void> _recordPermissionBlocked() async {
    final prefs = _ref.read(sharedPreferencesProvider);
    final total = (prefs.getInt(_kPermissionBlockedCount) ?? 0) + 1;
    await prefs.setInt(_kPermissionBlockedCount, total);
  }

  AlertEngineMetrics getMetrics() {
    final prefs = _ref.read(sharedPreferencesProvider);
    final byAlertKeySent = <String, int>{};

    for (final key in prefs.getKeys()) {
      if (key.startsWith(_kKeyPrefix)) {
        byAlertKeySent[key.substring(_kKeyPrefix.length)] = prefs.getInt(key) ?? 0;
      }
    }

    return AlertEngineMetrics(
      sentCount: prefs.getInt(_kSentCount) ?? 0,
      suppressedByCooldownCount: prefs.getInt(_kCooldownCount) ?? 0,
      suppressedByPermissionCount: prefs.getInt(_kPermissionBlockedCount) ?? 0,
      byAlertKeySent: byAlertKeySent,
      lastSentAtIso: prefs.getString(_kLastSentAt),
    );
  }

  Future<void> resetMetrics() async {
    final prefs = _ref.read(sharedPreferencesProvider);
    final keysToRemove = <String>[
      _kSentCount,
      _kCooldownCount,
      _kPermissionBlockedCount,
      _kLastSentAt,
      _kLastGlobalAlertMs,
      ...prefs.getKeys().where((k) => k.startsWith(_kKeyPrefix)),
    ];
    for (final k in keysToRemove) {
      await prefs.remove(k);
    }
  }

  Future<bool> _send({
    required String key,
    required int id,
    required String title,
    required String body,
    required int gapHours,
    String payload = 'recommendations',
  }) async {
    final prefs = _ref.read(sharedPreferencesProvider);
    final now = DateTime.now().millisecondsSinceEpoch;

    // İki farklı uyarı bildiriminin peş peşe patlamasını önle (en az 30 dk ara).
    final lastGlobal = prefs.getInt(_kLastGlobalAlertMs) ?? 0;
    if (now - lastGlobal < 30 * 60 * 1000) {
      await _recordCooldown();
      return false;
    }

    final storeKey = 'alert_last_$key';
    final last = prefs.getInt(storeKey) ?? 0;
    if (now - last < gapHours * 3600 * 1000) {
      await _recordCooldown();
      return false;
    }

    final shown = await NotificationService.instance.show(
      id: id,
      title: title,
      body: body,
      channel: NotificationService.alertChannel,
      payload: payload,
    );
    if (shown) {
      await prefs.setInt(storeKey, now);
      await prefs.setInt(_kLastGlobalAlertMs, now);
      await _recordSent(key);
      return true;
    } else {
      await _recordPermissionBlocked();
      return false;
    }
  }

  /// Doğrudan verilen hava ve sağlık verileriyle uyarı kurallarını değerlendirir.
  /// Tek seferde en fazla 1 öncelikli uyarı gönderir.
  Future<void> evaluateAndNotify({
    required WeatherModel weather,
    required int heartRate,
    double personalOffset = 0.0,
    double mlAdjustment = 0.0,
  }) async {
    if (FirebaseAuth.instance.currentUser == null) return;
    if (!_ref.read(consentProvider)) return;

    if (_ref.read(notifHealthProvider) && heartRate >= 120) {
      final sent = await _send(
        key: 'hr',
        id: 210,
        title: 'Nabzın yüksek',
        body: 'Nabzın $heartRate bpm. Biraz dinlen ve su iç.',
        gapHours: 2,
      );
      if (sent) return;
    }

    if (!_ref.read(notifExtremeProvider)) return;

    final evalHr = heartRate > 0 ? heartRate : 72;
    final advice = ComfortService.evaluate(
      weather,
      heartRate: evalHr,
      personalOffset: personalOffset,
      mlAdjustment: mlAdjustment,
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
      return;
    }
    if (weather.feelsLike <= 0) {
      await _send(
        key: 'cold',
        id: 202,
        title: 'Soğuk hava uyarısı',
        body: 'Hissedilen sıcaklık $feels°C. Kalın mont, bere ve eldiven almayı unutma.',
        gapHours: 6,
      );
      return;
    }
    if (weather.uvIndex >= 8) {
      final sent = await _send(
        key: 'uv',
        id: 203,
        title: 'Yüksek UV uyarısı',
        body: 'UV indeksi ${weather.uvIndex.round()}. Güneş kremi, şapka ve gözlük kullan.',
        gapHours: 6,
      );
      if (sent) return;
    }
    final aqi = weather.aqi;
    if (aqi != null && aqi > 80) {
      final sent = await _send(
        key: 'air',
        id: 204,
        title: 'Hava kalitesi kötü',
        body: 'Hava kalitesi indeksi $aqi. Açık havada uzun süre kalmamaya çalış.',
        gapHours: 6,
      );
      if (sent) return;
    }
    if (weather.isRainy) {
      final sent = await _send(
        key: 'rain',
        id: 205,
        title: 'Yağış var',
        body: 'Şemsiye veya yağmurluk almayı unutma.',
        gapHours: 4,
      );
      if (sent) return;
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

  /// Güncel veriyi okuyup değerlendirir (zamanlayıcı tarafından çağrılır).
  Future<void> check() async {
    if (FirebaseAuth.instance.currentUser == null) return;
    if (!_ref.read(consentProvider)) return;

    final weather = _ref.read(weatherProvider).valueOrNull;
    final bio = _ref.read(biometricsProvider);
    final steps = _ref.read(stepsProvider).steps;

    if (weather == null) return;

    final mlAdj = _ref.read(thermalMlProvider).predictAdjustment(
          temperatureC: weather.temperature,
          humidity: weather.humidity,
          windSpeedMs: weather.windSpeed,
          heartRate: bio.heartRate,
          dailySteps: steps,
        );

    await evaluateAndNotify(
      weather: weather,
      heartRate: bio.heartRate,
      personalOffset: _ref.read(personalOffsetProvider),
      mlAdjustment: mlAdj,
    );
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