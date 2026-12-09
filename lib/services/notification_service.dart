import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  void Function(String payload)? onTap;
  String? _pendingPayload;

  Future<void> init() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
    const settings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final payload = response.payload;
        if (payload == null || payload.isEmpty) return;
        if (onTap != null) {
          onTap!(payload);
        } else {
          _pendingPayload = payload;
        }
      },
    );
  }

  Future<void> requestPermissions() async {
    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
  }

  static Future<void> requestPermission() => instance.requestPermissions();

  Future<void> applySchedule({
    required bool daily,
    required bool feedback,
  }) async {
    if (!daily && !feedback) {
      await _plugin.cancelAll();
    }
  }

  Future<void> rescheduleAllNotifications() async {}

  static Future<void> rescheduleAll() => instance.rescheduleAllNotifications();

  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp == true) {
      return details?.notificationResponse?.payload;
    }
    return null;
  }

  String? takePending() {
    final p = _pendingPayload;
    _pendingPayload = null;
    return p;
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'isil_konfor_alerts',
      'Isıl Konfor Uyarıları',
      channelDescription: 'Isıl stres ve giyim konfor bildirimleri',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  static Future<void> showInstant({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) =>
      instance.showNotification(id: id, title: title, body: body, payload: payload);
}