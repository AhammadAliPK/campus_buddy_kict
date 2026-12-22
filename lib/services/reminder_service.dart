import 'dart:io';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata; 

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
    // Android 13+: runtime permission
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImpl?.requestNotificationsPermission();
    _ready = true;
  } 

  static Future<void> showNow(String title, String body) => 
 _plugin.show(id: 0, title: title, body: body,
 notificationDetails: _details);

 static Future<void> schedule(int id, String title, 
 String body, DateTime when) async { 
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
 static Future<void> cancel(int id) =>
 _plugin.cancel(id: id);

  // Bell 15 min before the earliest upcoming class day; id = code.hashCode.
  static Future<void> scheduleCourse(Course course) => schedule(
        course.code.hashCode, // stable id per course
        course.code,
        '${course.name} starts in 15 minutes',
        course.days
            .map((d) => nextOccurrence(d, course.startTime))
            .reduce((a, b) => a.isBefore(b) ? a : b) // earliest class day
            .subtract(const Duration(minutes: 15)),
      );

  // Next real class start: today if still ahead, else later in the week.
  //   "Monday 09:00",   asked Monday 08:00  -> today 09:00
  //   "Monday 09:00",   asked Monday 10:00  -> next Monday 09:00 (+7 days)
  //   "Thursday 15:30", asked Tuesday 16:00 -> this Thursday 15:30 (+2 days)
  static DateTime nextOccurrence(String day, String time) {
    const weekdays = {
      'Monday': DateTime.monday,
      'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday,
      'Thursday': DateTime.thursday,
      'Friday': DateTime.friday,
      'Saturday': DateTime.saturday,
      'Sunday': DateTime.sunday,
    };
    final parts = time.split(':');
    final now = DateTime.now();
    for (var i = 0; i <= 7; i++) {
      // now.day + i past month end rolls over correctly (Jan 32 -> Feb 1)
      final when = DateTime(now.year, now.month, now.day + i,
          int.parse(parts[0]), int.parse(parts[1]));
      if (when.weekday == weekdays[day] && when.isAfter(now)) return when;
    }
    throw ArgumentError.value(day, 'day', 'not a weekday name');
  }

  // Repeats every day at 'HH:MM' (first one today if still ahead, else tomorrow).
  static Future<void> daily(int id, String title, String body, String hhmm) async {
    final parts = hhmm.split(':');
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day,
        int.parse(parts[0]), int.parse(parts[1]));
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: when,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // same time every day
    );
  }

  // False when the user denied or later switched off notifications.
  static Future<bool> enabled() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return await android.areNotificationsEnabled() ?? false;
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    return (await ios?.checkPermissions())?.isEnabled ?? false;
  }

  static String get offHint => Platform.isIOS
      ? 'Notifications are off. Turn on: Settings → Notifications → Campus Buddy KICT'
      : 'Notifications are off. Turn on: Settings → Apps → Campus Buddy KICT → Notifications';

}
