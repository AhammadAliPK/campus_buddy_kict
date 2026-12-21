import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:flutter/foundation.dart';

class ReminderService {
  // Step 3: Shared notification plugin
  static final _plugin = FlutterLocalNotificationsPlugin();

  // Step 4: Android notification channel
  static const _channel = AndroidNotificationDetails(
    'campus_buddy_kict_reminders',
    'Class reminders',
    channelDescription: 'Reminders before your classes start',
    importance: Importance.high,
    priority: Priority.high,
  );

  // Notification appearance and behaviour
  static const _details = NotificationDetails(
    android: _channel,
    iOS: DarwinNotificationDetails(presentBanner: true, presentSound: true),
  );

  // Step 5: Initialise notification service
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');

    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );

    // Android 13+: Request notification permission
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidImpl?.requestNotificationsPermission();

    _ready = true;
  }

  // Step 6: Display an instant notification
  static Future<void> showNow(String title, String body) => _plugin.show(
    id: 0,
    title: title,
    body: body,
    notificationDetails: _details,
  );

  // Schedule a future notification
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
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  // Cancel a scheduled notification
  static Future<void> cancel(int id) => _plugin.cancel(id: id);

  // Week 10 Assignment 8: Daily prayer reminder
  static Future<void> scheduleDaily(
    int id,
    String title,
    String body,
    DateTime when,
  ) async {
    await init();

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

  // Check whether a reminder is already scheduled
  static Future<bool> isScheduled(int id) async {
    await init();

    final pending = await _plugin.pendingNotificationRequests();

    return pending.any((request) => request.id == id);
  }

  // Assignment 8: Check notification permission
  static Future<bool> notificationsAllowed() async {
    await init();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      return await android?.areNotificationsEnabled() ?? false;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();

      final permissions = await ios?.checkPermissions();

      return permissions?.isEnabled ?? false;
    }

    return false;
  }

  // Assignment 8: Permission-denied message
  static String get permissionMessage {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'Enable notifications in Settings > Notifications '
          '> Campus Buddy KICT';
    }

    return 'Enable notifications in Settings > Apps '
        '> Campus Buddy KICT > Notifications';
  }
}
