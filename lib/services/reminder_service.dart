import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:campus_buddy_kict/models/course.dart';

class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static DateTime nextOccurrence(String day, String time) {
    const weekdays = {
      'monday': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'friday': DateTime.friday,
      'saturday': DateTime.saturday,
      'sunday': DateTime.sunday,
    };
    final parts = time.split(':');
    final now = DateTime.now();
    final targetWeekday = weekdays[day.toLowerCase()] ?? now.weekday;
    final daysUntil = (targetWeekday - now.weekday + 7) % 7;

    var when = DateTime(
      now.year,
      now.month,
      now.day + daysUntil,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 7));
    }
    return when;
  }

  static Future<void> restoreCourseReminders(List<Course> courses) async {
    for (final c in courses) {
      if (!c.reminderOn || c.time.isEmpty) continue;
      final when = nextOccurrence(c.day, c.time)
          .subtract(const Duration(minutes: 15));
      await schedule(
        c.code.hashCode,
        c.code,
        '${c.name} starts in 15 minutes',
        when,
      );
    }
  }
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
    // Android 13+: runtime permission
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    _ready = true;
  }

  static Future<void> showNow(String title, String body) =>
      _plugin.show(id: 0, title: title, body: body,
          notificationDetails: _details);
  
  static Future<void> schedule(
    int id, 
    String title,
    String body, 
    DateTime when, {
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    if (!when.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: matchDateTimeComponents,
    );
  }

  static Future<void> cancel(int id) =>
      _plugin.cancel(id: id);

  static Future<bool> hasPermission() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      return await androidImpl.areNotificationsEnabled() ?? true;
    }

    final iosImpl = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (iosImpl != null) {
      final settings = await iosImpl.checkPermissions();
      return settings?.isEnabled ?? true;
    }

    return true;
  }
}