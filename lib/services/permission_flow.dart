import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/location_provider.dart';
import '../providers/steps_provider.dart';
import '../providers/weather_provider.dart';
import 'notification_service.dart';

Future<void> requestLocationPermission(WidgetRef ref) async {
  ref.invalidate(positionProvider);
  try {
    await ref.read(weatherProvider.future);
  } catch (_) {
    // Hata durumu UI kartında gösterilir.
  }
}

Future<void> runPermissionOnboarding(BuildContext context, WidgetRef ref) async {
  await NotificationService.requestPermission();
  if (!context.mounted) return;
  await ref.read(stepsProvider.notifier).start();
  if (!context.mounted) return;
  await requestLocationPermission(ref);
}