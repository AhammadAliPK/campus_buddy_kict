
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;

class ReminderService {
  // Single notification plugin instance
  static final _plugin = FlutterLocalNotificationsPlugin();

  // Notification channel
  static const _channel = AndroidNotificationDetails(
    'campus_buddy_kict_reminders',
    'Class reminders',
    channelDescription: 'Reminders before your classes start',
    importance: Importance.high,
    priority: Priority.high,
  );

  // Notification details for Android and iOS
  static const _details = NotificationDetails(
    android: _channel,
    iOS: DarwinNotificationDetails(
      presentBanner: true,
      presentSound: true,
    ),
  );

  // Prevent initialization from running more than once
  static bool _ready = false;

  // Initialize notification service and timezone
  static Future<void> init() async {
    if (_ready) return;

    // Setup Malaysia timezone
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));

    const android = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: android,
        iOS: ios,
      ),
    );

    // Android 13+: Request notification permission
    final androidImpl =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidImpl?.requestNotificationsPermission();

    _ready = true;
  }

  // Show notification immediately
  static Future<void> showNow(
    String title,
    String body,
  ) =>
      _plugin.show(
        id: 0,
        title: title,
        body: body,
        notificationDetails: _details,
      );

  // Schedule notification
  static Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime when,
  ) async {
    if (!when.isAfter(DateTime.now())) return;

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode:
          AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  // Cancel scheduled notification
  static Future<void> cancel(int id) =>
      _plugin.cancel(id: id);
}
