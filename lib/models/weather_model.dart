import 'package:flutter/material.dart' show IconData, Icons;

/// Open-Meteo'dan gelen anlık hava durumu verisi.
class WeatherModel {
  final double temperature; // °C
  final double feelsLike; // °C (hissedilen)
  final int humidity; // %
  final double windSpeed; // m/s
  final double pressure; // hPa (deniz seviyesi)
  final double uvIndex;
  final int weatherCode; // WMO kodu
  final bool isDay;
  final int? aqi; // Avrupa hava kalitesi indeksi (alınamazsa null)
  final DateTime updatedAt;

  WeatherModel({
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.pressure,
    required this.uvIndex,
    required this.weatherCode,
    required this.isDay,
    required this.aqi,
    required this.updatedAt,
  });

  factory WeatherModel.fromOpenMeteo(Map<String, dynamic> current, {int? aqi}) {
    double d(String key) => (current[key] as num?)?.toDouble() ?? 0;

    return WeatherModel(
      temperature: d('temperature_2m'),
      feelsLike: d('apparent_temperature'),
      humidity: (current['relative_humidity_2m'] as num?)?.round() ?? 0,
      windSpeed: d('wind_speed_10m'),
      pressure: d('pressure_msl'),
      uvIndex: d('uv_index'),
      weatherCode: (current['weather_code'] as num?)?.toInt() ?? 0,
      isDay: ((current['is_day'] as num?)?.toInt() ?? 1) == 1,
      aqi: aqi,
      updatedAt: DateTime.now(),
    );
  }

  /// Çevrimdışı önbellek için.
  Map<String, dynamic> toMap() => {
        't': temperature,
        'f': feelsLike,
        'h': humidity,
        'w': windSpeed,
        'p': pressure,
        'u': uvIndex,
        'c': weatherCode,
        'd': isDay,
        'a': aqi,
        'ts': updatedAt.millisecondsSinceEpoch,
      };

  factory WeatherModel.fromMap(Map<String, dynamic> m) {
    double d(String k) => (m[k] as num?)?.toDouble() ?? 0;
    return WeatherModel(
      temperature: d('t'),
      feelsLike: d('f'),
      humidity: (m['h'] as num?)?.toInt() ?? 0,
      windSpeed: d('w'),
      pressure: d('p'),
      uvIndex: d('u'),
      weatherCode: (m['c'] as num?)?.toInt() ?? 0,
      isDay: m['d'] as bool? ?? true,
      aqi: (m['a'] as num?)?.toInt(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch((m['ts'] as num?)?.toInt() ?? 0),
    );
  }

  bool get isRainy =>
      (weatherCode >= 51 && weatherCode <= 67) ||
      (weatherCode >= 80 && weatherCode <= 82) ||
      weatherCode >= 95;

  bool get isSnowy =>
      (weatherCode >= 71 && weatherCode <= 77) ||
      weatherCode == 85 ||
      weatherCode == 86;

  String get description {
    final c = weatherCode;
    if (c == 0) return 'Açık';
    if (c == 1) return 'Çoğunlukla Açık';
    if (c == 2) return 'Parçalı Bulutlu';
    if (c == 3) return 'Kapalı';
    if (c == 45 || c == 48) return 'Sisli';
    if (c >= 51 && c <= 57) return 'Çisenti';
    if (c >= 61 && c <= 67) return 'Yağmurlu';
    if (c >= 71 && c <= 77) return 'Kar Yağışlı';
    if (c >= 80 && c <= 82) return 'Sağanak Yağışlı';
    if (c == 85 || c == 86) return 'Kar Sağanağı';
    if (c == 96 || c == 99) return 'Dolu ve Fırtına';
    if (c >= 95) return 'Fırtınalı';
    return 'Bilinmeyen Durum';
  }

  IconData get icon {
    final c = weatherCode;
    if (c == 0) return isDay ? Icons.wb_sunny : Icons.nightlight_round;
    if (c == 1 || c == 2) return Icons.cloud_queue;
    if (c == 3) return Icons.cloud;
    if (c == 45 || c == 48) return Icons.blur_on;
    if (isSnowy) return Icons.ac_unit;
    if (c >= 95) return Icons.thunderstorm;
    if (isRainy) return Icons.water_drop;
    return Icons.cloud;
  }

  String get aqiLabel {
    final a = aqi;
    if (a == null) return '--';
    if (a <= 20) return 'İyi';
    if (a <= 40) return 'Makul';
    if (a <= 60) return 'Orta';
    if (a <= 80) return 'Kötü';
    if (a <= 100) return 'Çok Kötü';
    return 'Aşırı Kötü';
  }

  String get uvLabel {
    if (uvIndex < 3) return 'Düşük';
    if (uvIndex < 6) return 'Orta';
    if (uvIndex < 8) return 'Yüksek';
    if (uvIndex < 11) return 'Çok Yüksek';
    return 'Aşırı';
  }
}

/// Eski kodlarda kullanılan isim bozulmasın diye takma ad.
typedef Weather = WeatherModel;
