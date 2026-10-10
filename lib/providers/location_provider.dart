import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

final locationNameProvider = FutureProvider<String>((ref) async {
  try {
    // 1. Koordinatları al
    Position position = await Geolocator.getCurrentPosition();

    // 2. Koordinatları adrese çevir
    List<Placemark> placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (placemarks.isNotEmpty) {
      Placemark place = placemarks[0];
      // administrativeArea: Şehir (İl)
      // country: Ülke
      // (İsterseniz place.subAdministrativeArea ile ilçeyi de alabilirsiniz)
      return '${place.administrativeArea}, ${place.country}';
    }
    return 'Bilinmeyen Konum';
  } catch (e) {
    return 'Konum Alınamadı';
  }
});
