// <- ADD — the whole file is new
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;               // <- ADD
import 'package:timezone/data/latest_all.dart' as tzdata;    // <- ADD

class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationDetails(   // <- ADD
    'campus_buddy_kict_reminders',
    'Class reminders',
    channelDescription: 'Reminders before your classes start',
    importance: Importance.high,
    priority: Priority.high,
  );                                                    // <- ADD
  static const _details = NotificationDetails(          // <- ADD
    android: _channel,
    iOS: DarwinNotificationDetails(
      presentBanner: true,
      presentSound: true,
    ),
  );                                                    // <- ADD

  static bool _ready = false;                           // <- ADD

  static Future<void> init() async {                    // <- ADD
    if (_ready) return;
    tzdata.initializeTimeZones();                                  // <- ADD
    tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));      // <- ADD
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
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();

    _ready = true;
  }                                                     // <- ADD

  static Future<void> showNow(String title, String body) =>   // <- ADD
      _plugin.show(id: 0, title: title, body: body,
          notificationDetails: _details);                    // <- ADD

  static Future<void> schedule(int id, String title,         // <- ADD
      String body, DateTime when) async {                    // <- ADD
    if (!when.isAfter(DateTime.now())) return; // past = no-op
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }                                                          // <- ADD

  static Future<void> cancel(int id) =>                      // <- ADD
      _plugin.cancel(id: id);                                // <- ADD

  // Assignment 8 (1): repeats every day at the same time of day.
  // matchDateTimeComponents: DateTimeComponents.time = "match only HH:MM".
  static Future<void> scheduleDaily(int id, String title,
      String body, DateTime when) async {
    if (!when.isAfter(DateTime.now())) return; // past = no-op
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // Assignment 8 (2): are notifications switched on for this app?
  static Future<bool> notificationsAllowed() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      final options = await ios.checkPermissions();
      return options?.isEnabled ?? false;
    }
    return true; // other platforms: nothing to check
  }

  // Assignment 8 (2): where the user switches notifications back on
  static String get settingsPath =>
      defaultTargetPlatform == TargetPlatform.iOS
          ? 'Settings → Notifications → Campus Buddy KICT'
          : 'Settings → Apps → Campus Buddy KICT → Notifications';
}
