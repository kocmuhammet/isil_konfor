import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Cihazın GPS konumu. Hava durumu ve şehir adı bunu paylaşır;
/// bu provider yenilenince ikisi de otomatik yenilenir.
final positionProvider = FutureProvider<Position>((ref) async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw Exception('Konum servisi kapalı. Telefonun konumunu açın.');
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw Exception('Konum izni verilmedi.');
  }
  if (permission == LocationPermission.deniedForever) {
    throw Exception('Konum izni kalıcı olarak reddedildi. Telefon ayarlarından izin verin.');
  }

  try {
    // Hava durumu için şehir düzeyinde doğruluk yeterli; düşük doğruluk daha hızlıdır.
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.low,
      timeLimit: const Duration(seconds: 15),
    );
  } catch (_) {
    final last = await Geolocator.getLastKnownPosition();
    if (last != null) return last;
    throw Exception('Konum alınamadı. Açık bir alanda tekrar deneyin.');
  }
});

/// Konumun okunabilir adı (örn. "Esenyurt, İstanbul").
final locationNameProvider = FutureProvider<String>((ref) async {
  final position = await ref.watch(positionProvider.future);

  try {
    final placemarks =
        await placemarkFromCoordinates(position.latitude, position.longitude);
    if (placemarks.isNotEmpty) {
      final p = placemarks.first;
      final parts = [p.subAdministrativeArea, p.administrativeArea]
          .whereType<String>()
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();
      if (parts.isNotEmpty) return parts.join(', ');
      if (p.country != null && p.country!.isNotEmpty) return p.country!;
    }
  } catch (_) {
    // Adres çözümlenemezse koordinatları göster.
  }
  return '${position.latitude.toStringAsFixed(2)}, ${position.longitude.toStringAsFixed(2)}';
});