import 'dart:async';
import 'dart:io' show Platform;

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
  static const int scheduledTestId = 199;

  static const String _icon = 'ic_stat_isil';

  static const AndroidNotificationDetails dailyChannel = AndroidNotificationDetails(
    'daily_v2',
    'Günlük konfor özeti',
    channelDescription: 'Sabah giyim önerisi hatırlatması',
    importance: Importance.high,
    priority: Priority.high,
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
    'feedback_v2',
    'Konfor geri bildirimi',
    channelDescription: 'Nasıl hissettiğinizi soran hatırlatmalar',
    importance: Importance.high,
    priority: Priority.high,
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

    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        for (final ch in const [dailyChannel, alertChannel, feedbackChannel]) {
          await android.createNotificationChannel(
            AndroidNotificationChannel(
              ch.channelId,
              ch.channelName,
              description: ch.channelDescription,
              importance: ch.importance,
            ),
          );
        }
      }
    }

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

  Future<bool> hasPermission() async {
    final granted = (await Permission.notification.status).isGranted;
    if (!granted) return false;
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final enabled = await android?.areNotificationsEnabled();
      if (enabled == false) return false;
    }
    return true;
  }

  Future<bool> requestPermission() async {
    if (!_ready) await init();
    final status = await Permission.notification.request();
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
    }
    return status.isGranted || await hasPermission();
  }

  Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return (await android?.canScheduleExactNotifications()) ?? false;
  }

  Future<bool> requestExactAlarmsPermission() async {
    if (!Platform.isAndroid) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return (await android?.requestExactAlarmsPermission()) ?? false;
  }

  /// Anında bildirim gösterir. İzin yoksa göstermez ve false döner.
  Future<bool> show({
    required int id,
    required String title,
    required String body,
    AndroidNotificationDetails channel = alertChannel,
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
    required bool useExact,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));

    final mode = useExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: when,
        notificationDetails: NotificationDetails(android: channel),
        androidScheduleMode: mode,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      );
    } catch (_) {
      if (useExact) {
        // Tam zamanlı alarm izni reddedildiyse inexact moda güvenli düşüş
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
    }
  }

  /// Zamanlı bildirim sisteminin cihazda çalıştığını doğrulamak için 10 sn test kurar.
  Future<bool> scheduleTestInSeconds(int seconds) async {
    if (!_ready) await init();
    if (!await hasPermission()) return false;
    final useExact = await canScheduleExactAlarms();
    final when = tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds));

    try {
      await _plugin.zonedSchedule(
        id: scheduledTestId,
        title: 'Zamanlı bildirim testi',
        body: 'Günlük hatırlatıcı zamanlayıcısı sorunsuz çalışıyor.',
        scheduledDate: when,
        notificationDetails: const NotificationDetails(android: dailyChannel),
        androidScheduleMode: useExact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'recommendations',
      );
      return true;
    } catch (_) {
      await _plugin.zonedSchedule(
        id: scheduledTestId,
        title: 'Zamanlı bildirim testi',
        body: 'Günlük hatırlatıcı zamanlayıcısı sorunsuz çalışıyor.',
        scheduledDate: when,
        notificationDetails: const NotificationDetails(android: dailyChannel),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'recommendations',
      );
      return true;
    }
  }

  Future<List<PendingNotificationRequest>> pendingRequests() async {
    if (!_ready) await init();
    return _plugin.pendingNotificationRequests();
  }

  Future<void> cancel(int id) async {
    if (!_ready) await init();
    await _plugin.cancel(id: id);
  }

  /// Ayarlara göre zamanlanmış bildirimleri kurar / kaldırır.
  Future<void> applySchedule({required bool daily, required bool feedback}) async {
    if (!_ready) await init();
    final allowed = await hasPermission();
    final useExact = await canScheduleExactAlarms();

    if (daily && allowed) {
      await _scheduleDaily(
        id: dailyId,
        hour: 8,
        minute: 0,
        title: 'Günaydın! Bugün ne giysem?',
        body: 'Bugünün hava durumuna ve konforuna göre giyim önerin hazır.',
        channel: dailyChannel,
        payload: 'recommendations',
        useExact: useExact,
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
        useExact: useExact,
      );
      await _scheduleDaily(
        id: feedbackEveningId,
        hour: 20,
        minute: 0,
        title: 'Günün nasıl geçti?',
        body: 'Akşam konforunu bildirerek önerileri kişiselleştir.',
        channel: feedbackChannel,
        payload: 'feedback',
        useExact: useExact,
      );
    } else {
      await cancel(feedbackNoonId);
      await cancel(feedbackEveningId);
    }
  }
}
