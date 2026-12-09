import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/weather_model.dart';
import '../services/weather_service.dart';
import 'location_provider.dart';

final weatherServiceProvider = Provider<WeatherService>((ref) => WeatherService());

/// Canlı hava durumu. Konum değiştiğinde ya da positionProvider yenilendiğinde
/// otomatik olarak yeniden çekilir.
final weatherProvider = FutureProvider<WeatherModel>((ref) async {
  final position = await ref.watch(positionProvider.future);
  return ref.watch(weatherServiceProvider).fetch(
        latitude: position.latitude,
        longitude: position.longitude,
      );
});