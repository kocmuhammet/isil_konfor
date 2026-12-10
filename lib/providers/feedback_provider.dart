import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/comfort_service.dart';
import '../services/firestore_service.dart';
import 'health_provider.dart';
import 'settings_provider.dart';
import 'steps_provider.dart';
import 'thermal_ml_provider.dart';
import 'weather_provider.dart';

/// (voteDeğeri, emoji, kısaEtiket)
const List<(int, String, String)> feedbackOptions = [
  (-2, '🥶', 'Çok üşüyorum'),
  (-1, '🌬️', 'Biraz serin'),
  (0, '😌', 'Tam kıvamında'),
  (1, '☀️', 'Biraz sıcak'),
  (2, '🥵', 'Çok sıcak'),
];

/// Tek dokunuşla veya ayrıntılı formdan gelen konfor geri bildirimini kaydeder.
Future<bool> submitFeedback(
  WidgetRef ref, {
  required int vote,
  required String activity,
  String? note,
}) async {
  final weather = ref.read(weatherProvider).valueOrNull;
  if (weather == null) return false;

  final bio = ref.read(biometricsProvider);
  final steps = ref.read(stepsProvider).steps;
  final currentOffset = ref.read(personalOffsetProvider);

  final baseEval = ComfortService.evaluate(
    weather,
    heartRate: bio.heartRate,
    personalOffset: currentOffset,
  );
  await ref.read(thermalMlProvider.notifier).trainSample(
        temperatureC: weather.temperature,
        humidity: weather.humidity,
        windSpeedMs: weather.windSpeed,
        heartRate: bio.heartRate,
        dailySteps: steps,
        userVote: vote,
        basePmv: baseEval.pmv,
      );

  final uid = FirebaseAuth.instance.currentUser?.uid;

  // vote (-2..+2) değerini PMV kalibrasyon ofsetine (-0.6..+0.6) dönüştürür.
  final nextOffset = (currentOffset * 0.7 + (vote * 0.18) * 0.3).clamp(-0.6, 0.6);
  ref.read(personalOffsetProvider.notifier).set(double.parse(nextOffset.toStringAsFixed(3)));

  try {
    await ref.read(firestoreServiceProvider).addComfortFeedback({
      'uid': uid,
      'vote': vote,
      'activity': activity,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      'temperature': weather.temperature,
      'feelsLike': weather.feelsLike,
      'humidity': weather.humidity,
      'windSpeed': weather.windSpeed,
      'uvIndex': weather.uvIndex,
      'aqi': weather.aqi,
      'heartRate': bio.heartRate,
      'bodyTemp': bio.bodyTemp,
      'hrv': bio.hrv,
      'biometricSource': bio.sourceLabel,
      'simulatedBiometrics': bio.simulated,
      'stepsToday': steps,
      'personalOffset': nextOffset,
    });
    return true;
  } catch (_) {
    // Çevrimdışı veya Firestore kural kısıtında dahi yerel kalibrasyon uygulanmış olur.
    return true;
  }
}