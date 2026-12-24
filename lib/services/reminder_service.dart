import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:campus_buddy_kict/services/notes_db.dart';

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
    iOS: DarwinNotificationDetails(presentBanner: true, presentSound: true),
  );

  static bool _ready = false;
  static bool notificationsEnabled = true;

  static const _weekdayNumbers = {
    'Monday': DateTime.monday,
    'Tuesday': DateTime.tuesday,
    'Wednesday': DateTime.wednesday,
    'Thursday': DateTime.thursday,
    'Friday': DateTime.friday,
    'Saturday': DateTime.saturday,
    'Sunday': DateTime.sunday,
  };

  /// Next weekday-correct occurrence of a class time.
  static DateTime nextOccurrence(String day, String time) {
    final parts = time.split(':');
    final now = DateTime.now();
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final targetWeekday = _weekdayNumbers[day] ?? now.weekday;
    var daysAhead = (targetWeekday - now.weekday + 7) % 7;
    var when = DateTime(now.year, now.month, now.day, hour, minute);
    if (daysAhead == 0 && !when.isAfter(now)) {
      daysAhead = 7;
    }
    when = when.add(Duration(days: daysAhead));
    return when;
  }

  /// Re-schedule every saved course whose reminder was on.
  static Future<void> restoreCourseReminders() async {
    try {
      final courses = await NotesDb.instance.listCourses();
      for (final c in courses) {
        if (!c.reminderOn || c.time.isEmpty) continue;
        final when = nextOccurrence(
          c.day,
          c.time,
        ).subtract(const Duration(minutes: 15));
        if (when.isAfter(DateTime.now())) {
          await schedule(
            c.code.hashCode,
            c.code,
            '${c.name} starts in 15 minutes',
            when,
          );
        }
      }
    } catch (e) {
      debugPrint('ReminderService.restoreCourseReminders failed: $e');
    }
  }

  static Future<void> init() async {
    if (_ready) return;
    try {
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
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await androidImpl?.requestNotificationsPermission();
      if (granted != null) notificationsEnabled = granted;
      _ready = true;
    } catch (e) {
      debugPrint('ReminderService.init failed: $e');
    }
  }

  static Future<bool> checkNotificationsEnabled() async {
    try {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final enabled = await androidImpl?.areNotificationsEnabled();
      if (enabled != null) notificationsEnabled = enabled;
    } catch (e) {
      debugPrint('ReminderService.checkNotificationsEnabled failed: $e');
    }
    return notificationsEnabled;
  }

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

  static Future<void> scheduleDaily(
    int id,
    String title,
    String body,
    int hour,
    int minute,
  ) async {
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
}
