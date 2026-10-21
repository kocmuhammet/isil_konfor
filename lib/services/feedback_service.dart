import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/feedback_model.dart';
import '../providers/feedback_provider.dart';
import '../providers/health_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import '../providers/weather_provider.dart';
import 'comfort_service.dart';

/// (oy, emoji, etiket) - PDF Ek-2 ve Ek-3'teki beş seçenek.
const List<(int, String, String)> feedbackOptions = [
  (-2, '❄️', 'Çok Üşüdüm'),
  (-1, '🌬️', 'Serin'),
  (0, '🌡️', 'Rahat'),
  (1, '☀️', 'Sıcak'),
  (2, '💦', 'Terledim'),
];

const List<String> feedbackActivities = [
  'Oturma / Dinlenme',
  'Yürüyüş',
  'Hafif Egzersiz',
  'Koşu / Spor',
  'Diğer',
];

/// Anlık hava + biyometrik verileri ile birlikte geri bildirimi kaydeder.
/// Hava verisi yoksa false döner.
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
  final advice = ComfortService.evaluate(
    weather,
    heartRate: bio.heartRate,
    personalOffset: ref.read(personalOffsetProvider),
  );

  final fb = ComfortFeedback(
    time: DateTime.now(),
    vote: vote,
    activity: activity,
    note: (note == null || note.trim().isEmpty) ? null : note.trim(),
    temp: weather.temperature,
    feelsLike: weather.feelsLike,
    effTemp: advice.effTemp,
    humidity: weather.humidity,
    windKmh: weather.windSpeed * 3.6,
    uv: weather.uvIndex,
    heartRate: bio.heartRate,
    bodyTemp: bio.bodyTemp,
    hrv: bio.hrv,
    steps: steps,
    predictedScore: advice.score,
    bioSimulated: bio.simulated,
  );

  await ref.read(feedbackStoreProvider).add(fb);
  ref.read(feedbackVersionProvider.notifier).state++;

  // Buluta yalnızca KVKK açık rızası varsa gönderilir.
  if (ref.read(consentProvider)) {
    await _upload(fb);
  }
  return true;
}

Future<void> _upload(ComfortFeedback fb) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('feedback')
        .add({...fb.toMap(), 'createdAt': FieldValue.serverTimestamp()});
  } catch (_) {
    // Çevrimdışı ya da kurallar izin vermiyorsa yerel kayıt yine de geçerlidir.
  }
}
