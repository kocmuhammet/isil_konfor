import '../models/feedback_model.dart';

/// Geri bildirim kayıtlarını model analizi (tools/comfort_model/train_model.py)
/// için CSV metnine çevirir. Serbest metin notları kişisel veri içerebileceğinden
/// DIŞA AKTARILMAZ.
String feedbackToCsv(List<ComfortFeedback> items) {
  const header = [
    'time', 'vote', 'activity', 'temp', 'feelsLike', 'effTemp', 'humidity', 'windKmh',
    'uv', 'heartRate', 'bodyTemp', 'hrv', 'steps', 'predictedScore', 'bioSimulated', 'indoor',
  ];

  String esc(Object? v) {
    final s = '$v';
    if (s.contains(',') || s.contains('"') || s.contains('\n')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  final b = StringBuffer()..writeln(header.join(','));
  for (final f in items) {
    b.writeln([
      f.time.toIso8601String(),
      f.vote,
      f.activity,
      f.temp.toStringAsFixed(2),
      f.feelsLike.toStringAsFixed(2),
      f.effTemp.toStringAsFixed(2),
      f.humidity,
      f.windKmh.toStringAsFixed(1),
      f.uv.toStringAsFixed(1),
      f.heartRate,
      f.bodyTemp.toStringAsFixed(2),
      f.hrv,
      f.steps,
      f.predictedScore,
      f.bioSimulated,
      f.indoor,
    ].map(esc).join(','));
  }
  return b.toString();
}
