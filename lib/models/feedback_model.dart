/// Kullanıcının "şu an nasıl hissediyorsun?" geri bildirimi + o anki ölçümler.
/// vote: -2 Çok üşüdüm, -1 Serin, 0 Normal/Rahat, +1 Sıcak, +2 Terledim
class ComfortFeedback {
  final DateTime time;
  final int vote;
  final String activity;
  final String? note;
  final double temp;
  final double feelsLike;
  final double effTemp; // nabız düzeltmeli, kişisel kaydırma UYGULANMAMIŞ etkin sıcaklık
  final int humidity;
  final double windKmh;
  final double uv;
  final int heartRate;
  final double bodyTemp;
  final int hrv;
  final int steps;
  final int predictedScore;
  final bool bioSimulated;
  /// Oy verildiği anda kullanıcı iç mekânda mıydı? (false = dış mekân)
  /// Kişisel eşik ve ML yalnızca dış mekân oylarıyla öğrenir; iç mekân oyları
  /// ayrıca raporlanır (dış hava verisi iç mekân duyumunu temsil etmez).
  final bool indoor;

  const ComfortFeedback({
    required this.time,
    required this.vote,
    required this.activity,
    this.note,
    required this.temp,
    required this.feelsLike,
    required this.effTemp,
    required this.humidity,
    required this.windKmh,
    required this.uv,
    required this.heartRate,
    required this.bodyTemp,
    required this.hrv,
    required this.steps,
    required this.predictedScore,
    required this.bioSimulated,
    this.indoor = false,
  });

  Map<String, dynamic> toMap() => {
        'time': time.toIso8601String(),
        'vote': vote,
        'activity': activity,
        'note': note,
        'temp': temp,
        'feelsLike': feelsLike,
        'effTemp': effTemp,
        'humidity': humidity,
        'windKmh': windKmh,
        'uv': uv,
        'heartRate': heartRate,
        'bodyTemp': bodyTemp,
        'hrv': hrv,
        'steps': steps,
        'predictedScore': predictedScore,
        'bioSimulated': bioSimulated,
        'indoor': indoor,
      };

  factory ComfortFeedback.fromMap(Map<String, dynamic> m) {
    double d(String k) => (m[k] as num?)?.toDouble() ?? 0;
    int i(String k) => (m[k] as num?)?.toInt() ?? 0;
    return ComfortFeedback(
      time: DateTime.tryParse(m['time'] as String? ?? '') ?? DateTime.now(),
      vote: i('vote'),
      activity: m['activity'] as String? ?? 'Belirtilmedi',
      note: m['note'] as String?,
      temp: d('temp'),
      feelsLike: d('feelsLike'),
      effTemp: d('effTemp'),
      humidity: i('humidity'),
      windKmh: d('windKmh'),
      uv: d('uv'),
      heartRate: i('heartRate'),
      bodyTemp: d('bodyTemp'),
      hrv: i('hrv'),
      steps: i('steps'),
      predictedScore: i('predictedScore'),
      bioSimulated: m['bioSimulated'] as bool? ?? true,
      indoor: m['indoor'] as bool? ?? false,
    );
  }
}
