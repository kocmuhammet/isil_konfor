import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/weather_model.dart';

/// Open-Meteo üzerinden anlık ve 12 saatlik hava durumu ile hava kalitesini çeker.
/// API anahtarı gerektirmez.
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 12);

  Future<WeatherModel> fetch({
    required double latitude,
    required double longitude,
  }) async {
    final aqiFuture = _fetchAqi(latitude, longitude);

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current':
          'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,pressure_msl,wind_speed_10m,uv_index',
      'hourly': 'temperature_2m,apparent_temperature,weather_code',
      'forecast_hours': '12',
      'wind_speed_unit': 'ms',
      'timezone': 'auto',
    });

    try {
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) {
        throw Exception('Hava durumu servisi hata verdi (${response.statusCode}).');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final current = data['current'] as Map<String, dynamic>;
      final hourly = data['hourly'] as Map<String, dynamic>?;
      final aqi = await aqiFuture;
      return WeatherModel.fromOpenMeteo(current, aqi: aqi, hourly: hourly);
    } on SocketException {
      throw Exception('İnternet bağlantısı yok.');
    } on TimeoutException {
      throw Exception('Sunucu zamanında yanıt vermedi. Tekrar deneyin.');
    }
  }

  /// Geçmiş saatlerin gerçek hava koşullarını (Open-Meteo `past_days`) getirir.
  /// Anahtar: yerel saat başı (yıl, ay, gün, saat). Hata olursa boş harita döner.
  /// Geçmiş konfor skorları bugünün değil, o saatin havasıyla hesaplanmalıdır.
  Future<Map<DateTime, WeatherModel>> fetchPastHourly({
    required double latitude,
    required double longitude,
    int pastDays = 31,
  }) async {
    final result = <DateTime, WeatherModel>{};
    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'hourly':
            'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,pressure_msl,wind_speed_10m,uv_index',
        'past_days': pastDays.toString(),
        'forecast_days': '1',
        'wind_speed_unit': 'ms',
        'timezone': 'auto',
      });
      final response = await _client.get(uri).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return result;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final h = data['hourly'] as Map<String, dynamic>? ?? const <String, dynamic>{};
      List<dynamic> col(String k) => h[k] as List<dynamic>? ?? const [];
      double v(List<dynamic> l, int i) => i < l.length ? (l[i] as num?)?.toDouble() ?? 0.0 : 0.0;

      final times = col('time');
      final temp = col('temperature_2m');
      final hum = col('relative_humidity_2m');
      final feels = col('apparent_temperature');
      final day = col('is_day');
      final code = col('weather_code');
      final pres = col('pressure_msl');
      final wind = col('wind_speed_10m');
      final uv = col('uv_index');

      for (var i = 0; i < times.length; i++) {
        final dt = DateTime.tryParse(times[i].toString());
        if (dt == null) continue;
        final key = DateTime(dt.year, dt.month, dt.day, dt.hour);
        result[key] = WeatherModel(
          temperature: v(temp, i),
          feelsLike: v(feels, i),
          humidity: v(hum, i).round(),
          windSpeed: v(wind, i),
          pressure: v(pres, i),
          uvIndex: v(uv, i),
          weatherCode: v(code, i).round(),
          isDay: v(day, i) >= 1,
          aqi: null,
          updatedAt: key,
        );
      }
    } catch (_) {
      // Ağ hatasında geçmiş skorlar hesaplanmaz; ölçümler yine kaydedilir.
    }
    return result;
  }

  Future<int?> _fetchAqi(double lat, double lon) async {
    try {
      final uri = Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
        'latitude': lat.toString(),
        'longitude': lon.toString(),
        'current': 'european_aqi',
        'timezone': 'auto',
      });
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final value = (data['current'] as Map<String, dynamic>?)?['european_aqi'];
      return value is num ? value.round() : null;
    } catch (_) {
      return null;
    }
  }
}