import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:campus_buddy_kict/models/course.dart';

/// Week 10 — local notifications: "show now", class reminders that fire
/// even when the app is closed, and cancel.
///
/// Known limitation (also in the README): some phones (Xiaomi, Huawei, ...)
/// kill swiped-away apps hard enough that scheduled reminders never arrive.
class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  /// How long before class the reminder fires.
  static const minutesBefore = 15;

  /// The payload of the notification the user tapped. The shell listens to
  /// this and jumps to the matching tab.
  static final tapped = ValueNotifier<String?>(null);

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'campus_buddy_kict_channel', // channel id
      'Class reminders', // the name the user sees in Settings
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  // Every method awaits init() first, so it is safe to call init() from
  // several places — the real setup only runs once.
  static Future<void>? _ready;
  static Future<void> init() => _ready ??= _init();

  static Future<void> _init() async {
    // Timezones first — the plugin speaks TZDateTime, not DateTime.
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(); // asks permission on iOS
    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
      // the user tapped a notification while the app was running
      onDidReceiveNotificationResponse: (response) =>
          tapped.value = response.payload,
    );

    // Android 13+ needs the POST_NOTIFICATIONS runtime permission.
    // If the user says no, nothing crashes — the reminders just never show.
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    // The user tapped a notification while the app was CLOSED.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      tapped.value = launch!.notificationResponse?.payload;
    }
  }

  /// Pops up straight away.
  static Future<void> showNow(String title, String body) async {
    await init();
    await _plugin.show(
      id: 0,
      title: title,
      body: body,
      notificationDetails: _details,
      payload: 'home',
    );
  }

  /// Fires once, [delay] from now — for testing with the app closed.
  static Future<void> showIn(Duration delay, String title, String body) async {
    await init();
    await _plugin.zonedSchedule(
      id: 1,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.now(tz.local).add(delay),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: 'home',
    );
  }

  /// Cancels every class reminder, then schedules one weekly reminder per
  /// class day of every ENROLLED course. Call it after any change to the
  /// course list — the result is always "reminders = enrolled courses".
  static Future<void> syncCourses(List<Course> courses) async {
    await init();
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id >= 100) await _plugin.cancel(id: p.id); // 0 and 1 are tests
    }
    for (final course in courses.where((c) => c.enrolled)) {
      final start = startOf(course.time);
      if (start == null) continue; // e.g. 'TBA' — nothing to schedule
      for (final day in course.days) {
        final when = nextReminder(day, start.$1, start.$2);
        if (when == null) continue;
        await _plugin.zonedSchedule(
          id: _idFor(course.code, day),
          title: course.code,
          body: 'Class starts in $minutesBefore minutes · ${course.venue}',
          scheduledDate: tz.TZDateTime.from(when, tz.local),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          // repeat every week on the same weekday + time
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          payload: 'courses',
        );
      }
    }
  }

  /// '14:00–15:20' -> (14, 0). Accepts an en dash or a hyphen.
  /// Returns null when the text has no start time.
  static (int, int)? startOf(String time) {
    final parts = time.split(RegExp('[–-]')).first.trim().split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return (h, m);
  }

  /// Dart corner ⑦ — the class-reminder arithmetic.
  /// Next time a class on [day] at [hour]:[minute] is [minutesBefore] away:
  /// start from today at that time, walk forward to the right weekday,
  /// and if that moment has already passed, add a week.
  static DateTime? nextReminder(String day, int hour, int minute) {
    final weekday = dayOrder[day]; // Monday = 1 ... Sunday = 7, like DateTime
    if (weekday == null) return null;
    final now = DateTime.now();
    var start = DateTime(now.year, now.month, now.day, hour, minute);
    start = start.add(Duration(days: (weekday - start.weekday) % 7));
    var when = start.subtract(const Duration(minutes: minutesBefore));
    if (!when.isAfter(now)) when = when.add(const Duration(days: 7));
    return when;
  }

  /// A stable id per (course, day) that stays the same across restarts.
  /// 100+ so it never clashes with the test ids 0 and 1.
  static int _idFor(String code, String day) {
    var h = 0;
    for (final c in code.codeUnits) {
      h = (h * 31 + c) % 1000000;
    }
    return 100 + h * 10 + (dayOrder[day] ?? 0);
  }
}
