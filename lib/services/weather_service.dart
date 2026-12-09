import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather_model.dart';

class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<WeatherModel> fetch({
    required double latitude,
    required double longitude,
  }) =>
      fetchWeather(latitude: latitude, longitude: longitude);

  Future<WeatherModel> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    final weatherUri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=$latitude&longitude=$longitude'
      '&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m,surface_pressure,uv_index'
      '&timezone=auto',
    );

    final aqiUri = Uri.parse(
      'https://air-quality-api.open-meteo.com/v1/air-quality'
      '?latitude=$latitude&longitude=$longitude'
      '&current=european_aqi',
    );

    final weatherResp = await _client.get(weatherUri);
    if (weatherResp.statusCode != 200) {
      throw Exception('Hava durumu servisi yanıt vermedi (${weatherResp.statusCode}).');
    }

    final decoded = jsonDecode(weatherResp.body) as Map<String, dynamic>;
    final current = (decoded['current'] as Map<String, dynamic>?) ?? <String, dynamic>{};

    int? aqi;
    try {
      final aqiResp = await _client.get(aqiUri);
      if (aqiResp.statusCode == 200) {
        final aqiJson = jsonDecode(aqiResp.body) as Map<String, dynamic>;
        final aqiCurrent = aqiJson['current'] as Map<String, dynamic>?;
        final rawAqi = aqiCurrent?['european_aqi'];
        if (rawAqi is num) aqi = rawAqi.round();
      }
    } catch (_) {
      aqi = null;
    }

    final code = ((current['weather_code'] as num?) ?? 0).toInt();
    final isDayRaw = current['is_day'];
    final isDay = isDayRaw is bool ? isDayRaw : ((isDayRaw as num?) ?? 1) == 1;
    final temp = ((current['temperature_2m'] as num?) ?? 18.0).toDouble();
    final feelsLike = ((current['apparent_temperature'] as num?) ?? temp).toDouble();
    final humidity = ((current['relative_humidity_2m'] as num?) ?? 50).toInt();
    final windKmh = ((current['wind_speed_10m'] as num?) ?? 0.0).toDouble();
    final windSpeedMs = windKmh / 3.6;
    final pressure = ((current['surface_pressure'] as num?) ?? 1013.0).toDouble();
    final uvIndex = ((current['uv_index'] as num?) ?? 0.0).toDouble();

    return WeatherModel(
      temperature: temp,
      feelsLike: feelsLike,
      humidity: humidity,
      windSpeed: windSpeedMs,
      pressure: pressure,
      uvIndex: uvIndex,
      aqi: aqi,
      isDay: isDay,
      weatherCode: code,
      updatedAt: DateTime.now(),
    );
  }
}