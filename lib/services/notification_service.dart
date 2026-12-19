import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Kalıcı bildirim metrikleri anlık görüntüsü.
class NotificationMetrics {
  const NotificationMetrics({
    required this.shownCount,
    required this.scheduledCount,
    required this.tappedCount,
    required this.blockedByPermissionCount,
    required this.byChannelShown,
    required this.byPayloadTapped,
    required this.lastShownAtIso,
    required this.lastTappedAtIso,
  });

  final int shownCount;
  final int scheduledCount;
  final int tappedCount;
  final int blockedByPermissionCount;
  final Map<String, int> byChannelShown;
  final Map<String, int> byPayloadTapped;
  final String? lastShownAtIso;
  final String? lastTappedAtIso;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'shownCount': shownCount,
        'scheduledCount': scheduledCount,
        'tappedCount': tappedCount,
        'blockedByPermissionCount': blockedByPermissionCount,
        'byChannelShown': byChannelShown,
        'byPayloadTapped': byPayloadTapped,
        'lastShownAtIso': lastShownAtIso,
        'lastTappedAtIso': lastTappedAtIso,
      };
}

/// Yerel bildirimler: günlük özet, geri bildirim hatırlatmaları ve anlık uyarılar.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  String? _pending;

  // SharedPreferences metrik anahtarları
  static const String _kShownCount = 'notif_metric_shown_count';
  static const String _kScheduledCount = 'notif_metric_scheduled_count';
  static const String _kTappedCount = 'notif_metric_tapped_count';
  static const String _kBlockedCount = 'notif_metric_blocked_count';
  static const String _kLastShownAt = 'notif_metric_last_shown_at';
  static const String _kLastTappedAt = 'notif_metric_last_tapped_at';
  static const String _kChannelPrefix = 'notif_metric_ch_';
  static const String _kPayloadPrefix = 'notif_metric_pl_';

  /// Bildirime dokunulunca çağrılır (payload: 'feedback' | 'recommendations').
  void Function(String payload)? onTap;

  static const int dailyId = 100;
  static const int feedbackNoonId = 101;
  static const int feedbackEveningId = 102;
  static const int scheduledTestId = 199;

  static const String _icon = 'ic_stat_isil';
  static const String _fallbackIcon = '@mipmap/launcher_icon';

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
    // Bildirimden hızlı oy: düğme formu seçili oyla açar; kullanıcı iç/dış mekânı
    // seçip gönderir (oy gerekirse formda değiştirilebilir).
    actions: <AndroidNotificationAction>[
      AndroidNotificationAction('vote_-1', 'Üşüdüm', showsUserInterface: true, cancelNotification: true),
      AndroidNotificationAction('vote_0', 'Normal', showsUserInterface: true, cancelNotification: true),
      AndroidNotificationAction('vote_1', 'Sıcak', showsUserInterface: true, cancelNotification: true),
    ],
  );

  /// Bildirim yanıtını uygulama içi yönlendirme anahtarına çevirir.
  /// Hızlı oy düğmeleri 'feedback:<oy>' döndürür.
  static String? _routeFor(NotificationResponse r) {
    final a = r.actionId;
    if (a != null && a.startsWith('vote_')) return 'feedback:${a.substring(5)}';
    return r.payload;
  }

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));

    try {
      await _initialize(_icon);
    } on PlatformException {
      await _initialize(_fallbackIcon);
    }

    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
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

  Future<void> _initialize(String icon) async {
    await _plugin.initialize(
      settings: InitializationSettings(
        android: AndroidInitializationSettings(icon),
        iOS: const DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = _routeFor(response);
        if (payload == null || payload.isEmpty) return;
        unawaited(_recordTap(payload.split(':').first));
        final cb = onTap;
        if (cb != null) {
          cb(payload);
        } else {
          _pending = payload;
        }
      },
    );
  }

  // ---------------------------------------------------------------
  // Metrikler
  // ---------------------------------------------------------------
  Future<void> _recordShown(String channelId) async {
    final prefs = await SharedPreferences.getInstance();
    final total = (prefs.getInt(_kShownCount) ?? 0) + 1;
    final chKey = '$_kChannelPrefix$channelId';
    final chCount = (prefs.getInt(chKey) ?? 0) + 1;
    await prefs.setInt(_kShownCount, total);
    await prefs.setInt(chKey, chCount);
    await prefs.setString(_kLastShownAt, DateTime.now().toIso8601String());
  }

  Future<void> _recordScheduled([int count = 1]) async {
    final prefs = await SharedPreferences.getInstance();
    final total = (prefs.getInt(_kScheduledCount) ?? 0) + count;
    await prefs.setInt(_kScheduledCount, total);
  }

  Future<void> _recordBlocked() async {
    final prefs = await SharedPreferences.getInstance();
    final total = (prefs.getInt(_kBlockedCount) ?? 0) + 1;
    await prefs.setInt(_kBlockedCount, total);
  }

  Future<void> _recordTap(String payload) async {
    final prefs = await SharedPreferences.getInstance();
    final total = (prefs.getInt(_kTappedCount) ?? 0) + 1;
    final plKey = '$_kPayloadPrefix$payload';
    final plCount = (prefs.getInt(plKey) ?? 0) + 1;
    await prefs.setInt(_kTappedCount, total);
    await prefs.setInt(plKey, plCount);
    await prefs.setString(_kLastTappedAt, DateTime.now().toIso8601String());
  }

  Future<NotificationMetrics> getMetrics() async {
    final prefs = await SharedPreferences.getInstance();
    final byChannelShown = <String, int>{};
    final byPayloadTapped = <String, int>{};

    for (final key in prefs.getKeys()) {
      if (key.startsWith(_kChannelPrefix)) {
        byChannelShown[key.substring(_kChannelPrefix.length)] = prefs.getInt(key) ?? 0;
      } else if (key.startsWith(_kPayloadPrefix)) {
        byPayloadTapped[key.substring(_kPayloadPrefix.length)] = prefs.getInt(key) ?? 0;
      }
    }

    return NotificationMetrics(
      shownCount: prefs.getInt(_kShownCount) ?? 0,
      scheduledCount: prefs.getInt(_kScheduledCount) ?? 0,
      tappedCount: prefs.getInt(_kTappedCount) ?? 0,
      blockedByPermissionCount: prefs.getInt(_kBlockedCount) ?? 0,
      byChannelShown: byChannelShown,
      byPayloadTapped: byPayloadTapped,
      lastShownAtIso: prefs.getString(_kLastShownAt),
      lastTappedAtIso: prefs.getString(_kLastTappedAt),
    );
  }

  Future<void> resetMetrics() async {
    final prefs = await SharedPreferences.getInstance();
    final keysToRemove = <String>[
      _kShownCount,
      _kScheduledCount,
      _kTappedCount,
      _kBlockedCount,
      _kLastShownAt,
      _kLastTappedAt,
      ...prefs.getKeys().where(
            (k) => k.startsWith(_kChannelPrefix) || k.startsWith(_kPayloadPrefix),
          ),
    ];
    for (final k in keysToRemove) {
      await prefs.remove(k);
    }
  }

  // ---------------------------------------------------------------
  // İzin ve yönlendirme
  // ---------------------------------------------------------------
  String? takePending() {
    final p = _pending;
    _pending = null;
    return p;
  }

  Future<String?> launchPayload() async {
    if (!_ready) await init();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details != null && details.didNotificationLaunchApp) {
      final r = details.notificationResponse;
      final payload = r == null ? null : _routeFor(r);
      if (payload != null && payload.isNotEmpty) {
        unawaited(_recordTap(payload.split(':').first));
      }
      return payload;
    }
    return null;
  }

  Future<bool> hasPermission() async {
    final granted = (await Permission.notification.status).isGranted;
    if (!granted) return false;
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final enabled = await android?.areNotificationsEnabled();
      if (enabled == false) return false;
    }
    return true;
  }

  Future<bool> requestPermission() async {
    if (!_ready) await init();
    final status = await Permission.notification.request();
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
    }
    return status.isGranted || await hasPermission();
  }

  Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return (await android?.canScheduleExactNotifications()) ?? false;
  }

  Future<bool> requestExactAlarmsPermission() async {
    if (!Platform.isAndroid) return true;
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return (await android?.requestExactAlarmsPermission()) ?? false;
  }

  // ---------------------------------------------------------------
  // Gösterim ve zamanlama
  // ---------------------------------------------------------------
  Future<bool> show({
    required int id,
    required String title,
    required String body,
    AndroidNotificationDetails channel = alertChannel,
    String? payload,
  }) async {
    if (!_ready) await init();
    if (!await hasPermission()) {
      await _recordBlocked();
      return false;
    }
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: channel),
      payload: payload,
    );
    await _recordShown(channel.channelId);
    return true;
  }

  Future<bool> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) =>
      show(
        id: id,
        title: title,
        body: body,
        channel: alertChannel,
        payload: payload,
      );

  static Future<bool> showInstant({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) =>
      instance.showNotification(id: id, title: title, body: body, payload: payload);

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
    if (!when.isAfter(now.add(const Duration(minutes: 2)))) {
      when = when.add(const Duration(days: 1));
    }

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
      await _recordScheduled();
    } catch (_) {
      if (useExact) {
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
        await _recordScheduled();
      }
    }
  }

  Future<bool> scheduleTestInSeconds(int seconds) async {
    if (!_ready) await init();
    if (!await hasPermission()) {
      await _recordBlocked();
      return false;
    }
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
      await _recordScheduled();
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
      await _recordScheduled();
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
  /// Zaten kurulu olan alarmları uygulama açılışında tekrar tetiklemez.
  Future<void> applySchedule({
    required bool daily,
    required bool feedback,
    bool forceReschedule = false,
  }) async {
    if (!_ready) await init();
    final allowed = await hasPermission();
    if (!allowed && (daily || feedback)) {
      await _recordBlocked();
    }
    final useExact = await canScheduleExactAlarms();
    final pending = await _plugin.pendingNotificationRequests();
    final pendingIds = pending.map((e) => e.id).toSet();

    if (daily && allowed) {
      if (forceReschedule || !pendingIds.contains(dailyId)) {
        await cancel(dailyId);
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
      }
    } else {
      await cancel(dailyId);
    }

    if (feedback && allowed) {
      if (forceReschedule || !pendingIds.contains(feedbackNoonId)) {
        await cancel(feedbackNoonId);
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
      }
      if (forceReschedule || !pendingIds.contains(feedbackEveningId)) {
        await cancel(feedbackEveningId);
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
      }
    } else {
      await cancel(feedbackNoonId);
      await cancel(feedbackEveningId);
    }
  }

  /// Kayıtlı SharedPreferences tercihlerine göre zamanlamayı zorla yeniden kurar.
  Future<void> rescheduleAllNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await applySchedule(
      daily: prefs.getBool('notif_daily') ?? true,
      feedback: prefs.getBool('notif_feedback') ?? true,
      forceReschedule: true,
    );
  }

  static Future<void> rescheduleAll() => instance.rescheduleAllNotifications();
}