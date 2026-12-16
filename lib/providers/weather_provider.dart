import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/weather_model.dart';
import '../services/comfort_service.dart';
import '../services/weather_service.dart';
import 'location_provider.dart';

final weatherServiceProvider = Provider<WeatherService>((ref) => WeatherService());

/// Canlı hava durumu ve 12 saatlik tahmin akışı.
/// Konum değiştiğinde ya da positionProvider yenilendiğinde otomatik yenilenir.
final weatherProvider = FutureProvider<WeatherModel>((ref) async {
  final position = await ref.watch(positionProvider.future);
  return ref.watch(weatherServiceProvider).fetch(
        latitude: position.latitude,
        longitude: position.longitude,
      );
});

/// Önümüzdeki 12 saatlik tahmin listesini seçici (memoized) olarak sunar.
final hourlyWeatherProvider = Provider<List<HourlyWeatherPoint>>((ref) {
  return ref.watch(
    weatherProvider.select((asyncW) => asyncW.valueOrNull?.hourly ?? const []),
  );
});

/// Gün içi termal dalgalanma (ΔT) ve proaktif katmanlama analizini önbellekler.
final diurnalAnalysisProvider = Provider<DiurnalThermalAnalysis?>((ref) {
  final weather = ref.watch(weatherProvider.select((asyncW) => asyncW.valueOrNull));
  if (weather == null) return null;
  return ComfortService.analyzeDiurnal(weather);
});