import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:isil_konfor/models/feedback_model.dart';
import 'package:isil_konfor/models/weather_model.dart';
import 'package:isil_konfor/services/comfort_service.dart';
import 'package:isil_konfor/services/csv_export.dart';
import 'package:isil_konfor/services/feedback_store.dart';
import 'package:isil_konfor/services/history_store.dart';
import 'package:isil_konfor/services/thermal_ml_model.dart';

void main() {
  test('ComfortService combines PMV, ML adjustment, personal offset and penalties', () {
    final w = WeatherModel(
      temperature: 22.0,
      feelsLike: 22.0,
      humidity: 50,
      windSpeed: 2.0,
      pressure: 1013,
      uvIndex: 2,
      aqi: 20,
      isDay: true,
      weatherCode: 0,
      updatedAt: DateTime(2026, 10, 1, 12),
    );

    final ideal = ComfortService.evaluate(w);
    expect(ideal.score, 100);
    expect(ideal.risk, RiskLevel.low);
    expect(ideal.outfit, isNotEmpty);

    // High UV & poor AQI penalize score and raise risk
    final harsh = WeatherModel(
      temperature: 36.0,
      feelsLike: 37.0,
      humidity: 70,
      windSpeed: 1.0,
      pressure: 1008,
      uvIndex: 9,
      aqi: 90,
      isDay: true,
      weatherCode: 0,
      updatedAt: DateTime(2026, 10, 1, 14),
    );
    final harshAdvice = ComfortService.evaluate(harsh, heartRate: 125, mlAdjustment: 0.2);
    expect(harshAdvice.risk, RiskLevel.high);
    expect(harshAdvice.score, lessThan(40));
  });

  test('ThermalMlModel updates weights and predicts adjustment', () {
    var model = ThermalMlModel.initial();
    expect(
      model.predictAdjustment(
        temperatureC: 20,
        humidity: 50,
        windSpeedMs: 2,
        heartRate: 72,
        dailySteps: 3000,
      ),
      0.0,
    );

    for (var i = 0; i < 5; i++) {
      model = model.update(
        temperatureC: 20,
        humidity: 50,
        windSpeedMs: 2,
        heartRate: 72,
        dailySteps: 3000,
        targetResidual: -1.0,
      );
    }

    expect(model.sampleCount, 5);
    final pred = model.predictAdjustment(
      temperatureC: 20,
      humidity: 50,
      windSpeedMs: 2,
      heartRate: 72,
      dailySteps: 3000,
    );
    expect(pred, lessThan(0));
  });

  test('FeedbackStore persists feedback, computes personal offset, and exports CSV without notes', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = FeedbackStore(prefs);

    for (var i = 0; i < 5; i++) {
      await store.add(
        ComfortFeedback(
          time: DateTime(2026, 10, 1, 10 + i),
          vote: -1, // user feels cool at 22°C -> personal ideal temp ~25°C -> +3°C offset
          activity: 'Yürüyüş',
          note: 'Gizli not $i',
          temp: 22,
          feelsLike: 22,
          effTemp: 22,
          humidity: 50,
          windKmh: 5,
          uv: 2,
          heartRate: 75,
          bodyTemp: 36.5,
          hrv: 60,
          steps: 1500,
          predictedScore: 95,
          bioSimulated: false,
        ),
      );
    }

    expect(store.count, 5);
    expect(store.personalized, isTrue);
    expect(store.personalOffset(), closeTo(3.0, 0.01));

    final csv = feedbackToCsv(store.items);
    expect(csv, contains('time,vote,activity'));
    expect(csv, isNot(contains('Gizli not')));

    // Reload from SharedPreferences
    final reloaded = FeedbackStore(prefs);
    expect(reloaded.count, 5);
  });

  test('HistoryStore persists hourly and daily samples across reloads', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = HistoryStore(prefs);
    final now = DateTime.now();

    store.addSample(
      now,
      hr: 82,
      hrv: 55,
      temp: 36.7,
      stepsTotal: 2400,
      score: 88,
      voteLabel: 'Normal / Rahat',
    );

    final reloaded = HistoryStore(prefs);
    final hours = reloaded.hourly(now, demo: false);
    final currentHour = hours[now.hour];
    expect(currentHour, isNotNull);
    expect(currentHour!.simulated, isFalse);
    expect(currentHour.hr, 82);
    expect(currentHour.score, 88);
    expect(currentHour.voteLabel, 'Normal / Rahat');
  });
}
