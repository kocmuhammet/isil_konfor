import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/weather_model.dart';
import 'comfort_service.dart';
import 'notification_service.dart';

class AlertEngine {
  RiskLevel? _lastAlertedLevel;

  Future<void> evaluateAndNotify({
    required WeatherModel weather,
    required int heartRate,
    double personalOffset = 0.0,
    double mlAdjustment = 0.0,
  }) async {
    final advice = ComfortService.evaluate(
      weather,
      heartRate: heartRate,
      personalOffset: personalOffset,
      mlAdjustment: mlAdjustment,
    );

    if (advice.riskLevel == RiskLevel.high && _lastAlertedLevel != RiskLevel.high) {
      _lastAlertedLevel = RiskLevel.high;
      await NotificationService.showInstant(
        id: 1001,
        title: 'Isıl Konfor Uyarısı: ${advice.level}',
        body: advice.headline,
        payload: 'feedback',
      );
    } else if (advice.riskLevel != RiskLevel.high) {
      _lastAlertedLevel = advice.riskLevel;
    }
  }
}

final alertEngineProvider = Provider<AlertEngine>((ref) => AlertEngine());