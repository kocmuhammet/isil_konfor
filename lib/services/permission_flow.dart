import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../providers/location_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import 'notification_service.dart';

/// Konum iznini ister (kalıcı reddedildiyse ayarları açar) ve konumu yeniler.
Future<void> requestLocationPermission(WidgetRef ref) async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.deniedForever) {
    await Geolocator.openAppSettings();
    return;
  }
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  ref.invalidate(positionProvider);
}

/// İlk açılışta izinleri TEK TEK, sırayla ister.
/// (Aynı anda birden fazla izin istenirse Android penceresi göstermeyebilir.)
Future<void> runPermissionOnboarding(BuildContext context, WidgetRef ref) async {
  final prefs = ref.read(sharedPreferencesProvider);
  const flag = 'permissions_onboarded';
  if (prefs.getBool(flag) ?? false) return;

  final go = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('İzinler'),
      content: const Text(
        'Uygulamanın çalışması için sırayla birkaç izin isteyeceğiz:\n\n'
        '• Konum: bulunduğunuz yerin hava durumu\n'
        '• Fiziksel aktivite: adım sayınız\n'
        '• Bildirim: günlük giyim önerisi ve uyarılar\n\n'
        'İzinleri istediğiniz zaman Profil > Uygulama Ayarları bölümünden değiştirebilirsiniz.',
        style: TextStyle(height: 1.4),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Şimdi değil')),
        ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Devam')),
      ],
    ),
  );

  await prefs.setBool(flag, true);
  if (go != true) return;

  await requestLocationPermission(ref); // 1) konum
  await ref.read(stepsProvider.notifier).start(); // 2) fiziksel aktivite
  await NotificationService.instance.requestPermission(); // 3) bildirim
}
