import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/feedback_model.dart';
import '../providers/feedback_provider.dart';
import '../providers/health_provider.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import '../providers/thermal_ml_provider.dart';
import '../providers/weather_provider.dart';
import 'comfort_service.dart';

/// (oy, emoji, etiket) - PDF Ek-2 ve Ek-3'teki beş seçenek.
const List<(int, String, String)> feedbackOptions = [
  (-2, '❄️', 'Çok Üşüdüm'),
  (-1, '🌬️', 'Serin'),
  (0, '🌡️', 'Normal / Rahat'),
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

String feedbackVoteLabel(int vote) {
  for (final opt in feedbackOptions) {
    if (opt.$1 == vote) return opt.$3;
  }
  return 'Normal / Rahat';
}

/// Anlık hava + biyometrik verileri ile birlikte geri bildirimi kaydeder,
/// Online Ridge SGD ML modelini eğitir ve rıza varsa Firestore'a yükler.
/// Hava verisi yoksa false döner.
Future<bool> submitFeedback(
  WidgetRef ref, {
  required int vote,
  required String activity,
  required bool indoor,
  String? note,
}) async {
  final weather = ref.read(weatherProvider).valueOrNull;
  if (weather == null) return false;

  final bio = ref.read(biometricsProvider);
  final steps = ref.read(stepsProvider).steps;
  final personalOffset = ref.read(personalOffsetProvider);
  final mlModel = ref.read(thermalMlProvider);
  final evalHrv = bio.connected ? bio.hrv : 0;
  final evalSleep = bio.connected ? bio.sleepHours : 0.0;

  // Temel fiziksel değerlendirme (ML düzeltmesiz) ile hedef kalıntıyı eğit.
  final baseEval = ComfortService.evaluate(
    weather,
    heartRate: bio.heartRate,
    personalOffset: personalOffset,
    hrv: evalHrv,
    sleepHours: evalSleep,
  );
  // ML yalnızca dış mekân oylarıyla eğitilir: model dış hava verisini girdi olarak
  // kullandığından iç mekân oyları kişisel eşiği ve ağırlıkları yanlış yöne iter.
  if (!indoor) {
    await ref.read(thermalMlProvider.notifier).trainSample(
        temperatureC: weather.temperature,
        humidity: weather.humidity,
        windSpeedMs: weather.windSpeed,
        heartRate: bio.heartRate,
        dailySteps: steps,
        userVote: vote,
        basePmv: baseEval.pmv,
      );
  }

  // Güncel (kişisel eşik + termoregülasyon + ML) öngörüsünü kaydet.
  final mlAdj = mlModel.predictAdjustment(
    temperatureC: weather.temperature,
    humidity: weather.humidity,
    windSpeedMs: weather.windSpeed,
    heartRate: bio.heartRate,
    dailySteps: steps,
  );
  final advice = ComfortService.evaluate(
    weather,
    heartRate: bio.heartRate,
    personalOffset: personalOffset,
    mlAdjustment: mlAdj,
    hrv: evalHrv,
    sleepHours: evalSleep,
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
    indoor: indoor,
  );

  await ref.read(feedbackStoreProvider).add(fb);
  ref.read(feedbackVersionProvider.notifier).state++;

  if (ref.read(consentProvider)) {
    ref.read(historyStoreProvider).addSample(
          DateTime.now(),
          hr: bio.heartRate,
          hrv: bio.hrv,
          temp: bio.bodyTemp,
          stepsTotal: steps,
          score: advice.score.toDouble(),
          voteLabel: feedbackVoteLabel(vote),
        );
    ref.read(historyVersionProvider.notifier).state++;
    await _upload(fb, bioSource: bio.sourceLabel);
  }
  return true;
}

Future<void> _upload(ComfortFeedback fb, {required String bioSource}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('feedback')
        .add({
      ...fb.toMap(),
      'biometricSource': bioSource,
      'createdAt': FieldValue.serverTimestamp(),
    });
  } catch (_) {
    // Çevrimdışı ya da kurallar izin vermiyorsa yerel kayıt yine de geçerlidir.
  }
}