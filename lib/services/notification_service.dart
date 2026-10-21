import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Yerel bildirimler: günlük özet, geri bildirim hatırlatmaları ve anlık uyarılar.
///
/// Zamanlanmış bildirimler (günlük özet 08:00, geri bildirim 14:00 ve 20:00)
/// uygulama kapalıyken de gelir. Anlık uyarılar uygulama çalışırken (ön veya
/// arka planda) hava/nabız verisine göre gönderilir.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  String? _pending;

  /// Bildirime dokunulunca çağrılır (payload: 'feedback' | 'recommendations').
  void Function(String payload)? onTap;

  static const int dailyId = 100;
  static const int feedbackNoonId = 101;
  static const int feedbackEveningId = 102;

  static const String _icon = 'ic_stat_isil';

  static const AndroidNotificationDetails dailyChannel = AndroidNotificationDetails(
    'daily',
    'Günlük konfor özeti',
    channelDescription: 'Sabah giyim önerisi hatırlatması',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    icon: _icon,
  );

  static const AndroidNotificationDetails alertChannel = AndroidNotificationDetails(
    'alerts',
    'Hava ve sağlık uyarıları',
    channelDescription: 'Aşırı hava koşulları ve olağan dışı sağlık değişimleri',
    importance: Importance.high,
    priority: Priority.high,
    icon: _icon,
  );

  static const AndroidNotificationDetails feedbackChannel = AndroidNotificationDetails(
    'feedback',
    'Konfor geri bildirimi',
    channelDescription: 'Nasıl hissettiğinizi soran hatırlatmalar',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    icon: _icon,
  );

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    // Uygulama Türkiye odaklı: sabit saat dilimi (UTC+3, yaz/kış saati yok).
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null) return;
        final cb = onTap;
        if (cb != null) {
          cb(payload);
        } else {
          _pending = payload;
        }
      },
    );
    _ready = true;
  }

  /// UI hazır olmadan gelen dokunuş varsa bir kez döndürür.
  String? takePending() {
    final p = _pending;
    _pending = null;
    return p;
  }

  /// Uygulama bir bildirime dokunularak (kapalıyken) açıldıysa payload'ı verir.
  Future<String?> launchPayload() async {
    if (!_ready) await init();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details != null && details.didNotificationLaunchApp) {
      return details.notificationResponse?.payload;
    }
    return null;
  }

  Future<bool> hasPermission() async => (await Permission.notification.status).isGranted;

  Future<bool> requestPermission() async {
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  /// Anında bildirim gösterir. İzin yoksa göstermez ve false döner.
  Future<bool> show({
    required int id,
    required String title,
    required String body,
    required AndroidNotificationDetails channel,
    String? payload,
  }) async {
    if (!_ready) await init();
    if (!await hasPermission()) return false;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: channel),
      payload: payload,
    );
    return true;
  }

  Future<void> _scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required AndroidNotificationDetails channel,
    required String payload,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (when.isBefore(now)) when = when.add(const Duration(days: 1));

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: when,
      notificationDetails: NotificationDetails(android: channel),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payload,
    );
  }

  Future<void> cancel(int id) async {
    if (!_ready) await init();
    await _plugin.cancel(id: id);
  }

  /// Ayarlara göre zamanlanmış bildirimleri kurar / kaldırır.
  Future<void> applySchedule({required bool daily, required bool feedback}) async {
    if (!_ready) await init();
    final allowed = await hasPermission();

    if (daily && allowed) {
      await _scheduleDaily(
        id: dailyId,
        hour: 8,
        minute: 0,
        title: 'Günaydın! Bugün ne giysem?',
        body: 'Bugünün hava durumuna ve konforuna göre giyim önerin hazır.',
        channel: dailyChannel,
        payload: 'recommendations',
      );
    } else {
      await cancel(dailyId);
    }

    if (feedback && allowed) {
      await _scheduleDaily(
        id: feedbackNoonId,
        hour: 14,
        minute: 0,
        title: 'Şu an nasıl hissediyorsun?',
        body: 'Konfor durumunu bildir, kişisel eşiğini birlikte öğrenelim.',
        channel: feedbackChannel,
        payload: 'feedback',
      );
      await _scheduleDaily(
        id: feedbackEveningId,
        hour: 20,
        minute: 0,
        title: 'Günün nasıl geçti?',
        body: 'Akşam konforunu bildirerek önerileri kişiselleştir.',
        channel: feedbackChannel,
        payload: 'feedback',
      );
    } else {
      await cancel(feedbackNoonId);
      await cancel(feedbackEveningId);
    }
  }
}
