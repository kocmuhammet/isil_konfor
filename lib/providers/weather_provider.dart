import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/weather_model.dart';
import '../services/weather_service.dart';
import 'location_provider.dart';
import 'settings_provider.dart';

final weatherServiceProvider = Provider<WeatherService>((ref) => WeatherService());

const String _cacheKey = 'weather_cache_v1';

/// Son başarılı hava verisi (6 saatten eskiyse yok sayılır). Uygulama açılırken
/// canlı veri gelene kadar ve internet yokken ekranda gösterilir.
final cachedWeatherProvider = Provider<WeatherModel?>((ref) {
  final raw = ref.watch(sharedPreferencesProvider).getString(_cacheKey);
  if (raw == null) return null;
  try {
    final w = WeatherModel.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    if (DateTime.now().difference(w.updatedAt) > const Duration(hours: 6)) return null;
    return w;
  } catch (_) {
    return null;
  }
});

/// Canlı hava durumu. Konum değiştiğinde ya da positionProvider yenilendiğinde
/// otomatik olarak yeniden çekilir. En geç 20 sn içinde sonuç ya da hata verir
/// (sonsuza kadar "yükleniyor" kalmaz).
final weatherProvider = FutureProvider<WeatherModel>((ref) async {
  final position = await ref.watch(positionProvider.future);
  final weather = await ref
      .watch(weatherServiceProvider)
      .fetch(position.latitude, position.longitude)
      .timeout(
        const Duration(seconds: 20),
        onTimeout: () => throw Exception('Hava durumu sunucusu zamanında yanıt vermedi. Tekrar deneyin.'),
      );
  ref.read(sharedPreferencesProvider).setString(_cacheKey, jsonEncode(weather.toMap()));
  return weather;
});
