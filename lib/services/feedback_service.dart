import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/health_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import '../providers/weather_provider.dart';
import 'firestore_service.dart';

/// (voteDeğeri, emoji, kısaEtiket)
const List<(int, String, String)> feedbackOptions = [
  (-2, '🥶', 'Çok üşüyorum'),
  (-1, '🌬️', 'Biraz serin'),
  (0, '😌', 'Tam kıvamında'),
  (1, '☀️', 'Biraz sıcak'),
  (2, '🥵', 'Çok sıcak'),
];

class FeedbackService {
  FeedbackService._();

  /// Konfor geri bildirimini yerel kalibrasyon ofsetine uygular ve Firestore'a yazar.
  static Future<bool> submit(
    WidgetRef ref, {
    required int vote,
    required String activity,
    String? note,
  }) async {
    final weather = ref.read(weatherProvider).valueOrNull;
    if (weather == null) return false;

    final bio = ref.read(biometricsProvider);
    final steps = ref.read(stepsProvider).steps;
    final uid = FirebaseAuth.instance.currentUser?.uid;

    final currentOffset = ref.read(personalOffsetProvider);
    final nextOffset = (currentOffset * 0.7 + (vote * 0.18) * 0.3).clamp(-0.6, 0.6).toDouble();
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
      // Bağlantı veya Firestore kural hatasında yerel kalibrasyon korunur.
      return true;
    }
  }
}

/// Ekranların doğrudan çağırdığı üst düzey yardımcı fonksiyon.
Future<bool> submitFeedback(
  WidgetRef ref, {
  required int vote,
  required String activity,
  String? note,
}) =>
    FeedbackService.submit(ref, vote: vote, activity: activity, note: note);