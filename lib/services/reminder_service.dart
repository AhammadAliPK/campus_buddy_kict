import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:campus_buddy_kict/models/course.dart';

class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationDetails(
    'campus_buddy_kict_reminders',
    'Class reminders',
    channelDescription: 'Reminders before your classes start',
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

    // Android 13+ runtime permission
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();

    _ready = true;
  }

  /// Checks whether notifications are currently permitted on this device.
  static Future<bool> hasPermission() async {
    await init();
    if (Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final enabled = await androidImpl?.areNotificationsEnabled();
      if (enabled == true) return true;
      return await androidImpl?.requestNotificationsPermission() ?? false;
    }
    if (Platform.isIOS) {
      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await iosImpl?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  /// Platform-specific instructions shown in the permission-denied SnackBar.
  static String get permissionSettingsPath => Platform.isIOS
      ? 'Settings → Notifications → Campus Buddy KICT'
      : 'Settings → Apps → Campus Buddy KICT → Notifications';

  static Future<void> showNow(String title, String body) => _plugin.show(
    id: 0,
    title: title,
    body: body,
    notificationDetails: _details,
  );

  static Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime when,
  ) async {
    await init();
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

  /// Repeats every day at [hour]:[minute] (used for daily Fajr reminder).
  static Future<void> scheduleDaily(
    int id,
    String title,
    String body,
    int hour,
    int minute,
  ) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancel(int id) => _plugin.cancel(id: id);

  static const _dayOrder = {
    'Monday': DateTime.monday,
    'Tuesday': DateTime.tuesday,
    'Wednesday': DateTime.wednesday,
    'Thursday': DateTime.thursday,
    'Friday': DateTime.friday,
    'Saturday': DateTime.saturday,
    'Sunday': DateTime.sunday,
  };

  /// Weekday-correct next class occurrence (supports '14:00' or '08:30-10:00').
  static DateTime nextClassOccurrence(String day, String time) {
    final startTime = time.split('-')[0].trim();
    final parts = startTime.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    final now = DateTime.now();
    final targetWeekday = _dayOrder[day] ?? now.weekday;
    final daysAhead = (targetWeekday - now.weekday + 7) % 7;

    var when = DateTime(now.year, now.month, now.day, hour, minute)
        .add(Duration(days: daysAhead));
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 7));
    }
    return when;
  }

  /// Re-schedules all courses that have reminderOn == true (called on app start).
  static Future<void> restoreCourseReminders(List<Course> courses) async {
    await init();
    for (final c in courses) {
      if (!c.reminderOn || c.time.trim().isEmpty) continue;
      final when = nextClassOccurrence(c.day, c.time)
          .subtract(const Duration(minutes: 15));
      await schedule(
        c.code.hashCode,
        c.code,
        '${c.name} starts in 15 minutes',
        when,
      );
    }
  }
}