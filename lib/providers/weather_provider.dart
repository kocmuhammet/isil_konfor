import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import '../models/weather_model.dart';

// Open-Meteo'nun hava durumu kodlarını Türkçe metne çeviren yardımcı fonksiyonumuz
String _getWeatherDescription(int code) {
  if (code == 0) return 'Açık / Güneşli';
  if (code == 1 || code == 2 || code == 3) return 'Parçalı Bulutlu';
  if (code == 45 || code == 48) return 'Sisli';
  if (code >= 51 && code <= 67) return 'Yağmurlu';
  if (code >= 71 && code <= 77) return 'Kar Yağışlı';
  if (code >= 80 && code <= 82) return 'Sağanak Yağışlı';
  if (code >= 95) return 'Fırtınalı';
  return 'Bilinmeyen Durum';
}

Future<Position> _determinePosition() async {
  bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) return Future.error('Konum servisleri kapalı.');

  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied)
      return Future.error('Konum izinleri reddedildi.');
  }

  if (permission == LocationPermission.deniedForever) {
    return Future.error('Konum izinleri kalıcı olarak reddedildi.');
  }

  return await Geolocator.getCurrentPosition();
}

final weatherProvider = FutureProvider<Weather>((ref) async {
  try {
    final position = await _determinePosition();

    // YENİ: Hiçbir API anahtarı istemeyen, doğrudan çalışan Open-Meteo servisi!
    final url = Uri.parse(
      'https://api.open-meteo.com/v1/forecast?latitude=${position.latitude}&longitude=${position.longitude}&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m&wind_speed_unit=ms',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final jsonData = jsonDecode(response.body);
      final current = jsonData['current'];

      // Gelen veriyi (fromJson kullanmadan) doğrudan kendi modelimize dolduruyoruz
      return Weather(
        temperature: current['temperature_2m'].toDouble(),
        feelsLike: current['apparent_temperature'].toDouble(),
        description: _getWeatherDescription(current['weather_code']),
        humidity: current['relative_humidity_2m'].toInt(),
        windSpeed: current['wind_speed_10m'].toDouble(),
      );
    } else {
      throw Exception('Sunucu Hatası (Kod: ${response.statusCode})');
    }
  } catch (e) {
    throw Exception('Hata: $e');
  }
});
