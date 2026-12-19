// <- ADD (Week 10) — the whole file is new
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz; // Step 9
import 'package:timezone/data/latest_all.dart' as tzdata; // Step 9

class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  // Step 4: what a notification looks like
  static const _channel = AndroidNotificationDetails(
    'campus_buddy_kict_reminders',
    'Class reminders',
    channelDescription: 'Reminders before your classes start',
    importance: Importance.high,
    priority: Priority.high,
  );
  static const _details = NotificationDetails(
    android: _channel,
    iOS: DarwinNotificationDetails(presentBanner: true, presentSound: true),
  );

  // Step 5: ask permission, set up once
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    // try/catch (not in the lab): on a platform the plugin can't run on
    // (Windows desktop, widget tests) the app should still start
    try {
      tzdata.initializeTimeZones(); // Step 9
      tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur')); // Step 9

      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
      );

      // Android 13+: runtime permission
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidImpl?.requestNotificationsPermission();

      _ready = true;
    } catch (e) {
      debugPrint('ReminderService: notifications unavailable — $e');
    }
  }

  // Step 6: show a notification right now
  static Future<void> showNow(String title, String body) => _plugin.show(
    id: 0,
    title: title,
    body: body,
    notificationDetails: _details,
  );

  // Step 10: schedule one for later, and its twin cancel()
  static Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime when,
  ) async {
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
