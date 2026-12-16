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