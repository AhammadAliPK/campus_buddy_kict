import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;

/// Week 10: local notifications — show one now, schedule one later, cancel.
/// Everything is static, so screens just call ReminderService.init() etc.
///
/// Known limitation (teaching app): some phones (Xiaomi, Huawei, ...) kill
/// scheduled reminders when the app is swiped away from recents.
class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  // Android 8+: every notification belongs to a user-visible channel.
  static const _channel = AndroidNotificationDetails(
    'campus_buddy_kict_reminders',
    'Class reminders',
    channelDescription: 'Reminders before your classes start',
    importance: Importance.high, // heads-up banner + sound
    priority: Priority.high,
  );

  static const _details = NotificationDetails(
    android: _channel,
    // iOS has no channels; these decide what shows while the app is open.
    iOS: DarwinNotificationDetails(
      presentBanner: true,
      presentSound: true,
    ),
  );

  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    // The scheduler speaks TZDateTime: load the zones, pin Kuala Lumpur.
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
      );

      // Android 13+: runtime permission (POST_NOTIFICATIONS).
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
    } catch (_) {
      // No notification plugin here (widget tests, desktop/web): the app
      // keeps working, it just can't notify.
      return;
    }

    _ready = true;
  }

  static Future<void> showNow(String title, String body) => _plugin.show(
      id: 0, title: title, body: body, notificationDetails: _details);

  static Future<void> schedule(
      int id, String title, String body, DateTime when) async {
    if (!when.isAfter(DateTime.now())) return; // past = no-op
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  static Future<void> cancel(int id) => _plugin.cancel(id: id);
}
