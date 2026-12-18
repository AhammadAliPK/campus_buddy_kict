import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:campus_buddy_kict/services/reminder_times.dart';

class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<void>? _initialising;

  static const fajrId = 1;

  static bool get supported =>
      Platform.isAndroid || Platform.isIOS;

  static const _channel = AndroidNotificationDetails(
    'campus_buddy_kict_reminders',
    'Class reminders',
    channelDescription: 'Reminders for classes and Fajr',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const _details = NotificationDetails(
    android: _channel,
    iOS: DarwinNotificationDetails(
      presentBanner: true,
      presentSound: true,
    ),
  );

  // Assignment 8: permission-denied instructions.
  static String get settingsMessage => Platform.isIOS
      ? 'Turn on notifications in Settings > Notifications > Campus Buddy KICT.'
      : 'Turn on notifications in Settings > Apps > Campus Buddy KICT > Notifications.';

  // Initialise the notification service only once.
  static Future<void> init() {
    return _initialising ??= _initialise();
  }

  static Future<void> _initialise() async {
    tzdata.initializeTimeZones();

    tz.setLocalLocation(
      tz.getLocation('Asia/Kuala_Lumpur'),
    );

    if (!supported) return;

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

    // Request notification permission on Android 13 and above.
    final androidImpl =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidImpl?.requestNotificationsPermission();
  }

  // Check whether the user has enabled notifications.
  static Future<bool> allowed() async {
    await init();

    if (Platform.isAndroid) {
      final android =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      return await android?.areNotificationsEnabled() ?? false;
    }

    if (Platform.isIOS) {
      final ios =
          _plugin.resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();

      final permission = await ios?.checkPermissions();

      return permission?.isEnabled ?? false;
    }

    return false;
  }

  // Retrieve notifications that are still scheduled.
  static Future<Set<int>> pendingIds() async {
    await init();

    if (!supported) return {};

    final pending = await _plugin.pendingNotificationRequests();

    return pending.map((item) => item.id).toSet();
  }

  // Generate a consistent notification ID for each course.
  static int courseId(String code) {
    var id = 0;

    for (final unit in code.trim().codeUnits) {
      id = (id * 31 + unit) & 0x3fffffff;
    }

    return id + 1000;
  }

  // Display an immediate notification.
  static Future<void> showNow(
    String title,
    String body,
  ) async {
    await init();

    await _plugin.show(
      id: 0,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }

  // Schedule a notification for a future time.
  static Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime when, {
    bool daily = false,
  }) async {
    await init();

    if (!when.isAfter(DateTime.now())) {
      throw const FormatException(
        'Please choose a future reminder time.',
      );
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode:
          AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents:
          daily ? DateTimeComponents.time : null,
    );
  }

  // Assignment 8: schedule a daily Fajr notification.
  static Future<void> scheduleFajr(String time) async {
    await init();

    final when = ReminderTimes.nextFajr(
      time,
      tz.TZDateTime.now(tz.local),
    );

    await schedule(
      fajrId,
      'Daily prayer reminder',
      'Fajr at $time',
      when,
      daily: true,
    );
  }

  // Cancel a scheduled notification.
  static Future<void> cancel(int id) async {
    await init();

    if (supported) {
      await _plugin.cancel(id: id);
    }
  }
}