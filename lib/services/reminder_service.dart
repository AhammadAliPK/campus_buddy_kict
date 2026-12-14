import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void>? _initialization;
  static Future<void>? _permissionRequest;

  static final campusLocation = _loadCampusLocation();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'campus_buddy_kict_reminders',
      'Campus reminders',
      channelDescription: 'Reminders for classes and prayer',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(presentBanner: true, presentSound: true),
  );

  static tz.Location _loadCampusLocation() {
    tzdata.initializeTimeZones();
    return tz.getLocation('Asia/Kuala_Lumpur');
  }

  static Future<void> init() async {
    try {
      await (_initialization ??= _initialize());
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  static Future<void> _initialize() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  static Future<void> requestPermission() =>
      _permissionRequest ??= _requestPermission();

  static Future<void> _requestPermission() async {
    try {
      await init();
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (_) {
      _permissionRequest = null;
      rethrow;
    }
  }

  static Future<void> showNow(String title, String body) async {
    await init();
    await _plugin.show(
      id: 0,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }

  static Future<bool> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    await init();
    await _permissionRequest;
    if (!when.isAfter(DateTime.now())) return false;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, campusLocation),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  static Future<void> cancel(int id) async {
    await init();
    await _plugin.cancel(id: id);
  }

  static Future<Set<int>> pendingIds() async {
    await init();
    return {
      for (final request in await _plugin.pendingNotificationRequests())
        request.id,
    };
  }

  // Keep course IDs stable across restarts and reserve low IDs for other reminders.
  static int courseId(String code) {
    var hash = 0;
    for (final unit in code.trim().toUpperCase().codeUnits) {
      hash = (31 * hash + unit) & 0x3fffffff;
    }
    return 100 + hash;
  }

  static (int, int)? parseTime(String value) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})(?:\s|[-–]|$)')
        .firstMatch(value.trim());
    if (match == null) return null;
    final hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    return hour < 24 && minute < 60 ? (hour, minute) : null;
  }

  static tz.TZDateTime? nextClass(String day, String time, DateTime after) {
    const weekdays = {
      'monday': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'friday': DateTime.friday,
      'saturday': DateTime.saturday,
      'sunday': DateTime.sunday,
    };
    final weekday = weekdays[day.trim().toLowerCase()];
    final clock = parseTime(time);
    if (weekday == null || clock == null) return null;

    // Monday 09:00, asked Monday 08:00: today at 09:00.
    // Monday 09:00, asked Monday 10:00: next Monday at 09:00.
    // Monday 09:00, asked Sunday 23:00: tomorrow at 09:00.
    final local = tz.TZDateTime.from(after, campusLocation);
    final days = (weekday - local.weekday) % 7;
    final (hour, minute) = clock;
    final date = tz.TZDateTime(
      campusLocation,
      local.year,
      local.month,
      local.day + days,
      hour,
      minute,
    );
    return date.isAfter(local)
        ? date
        : tz.TZDateTime(
            campusLocation,
            date.year,
            date.month,
            date.day + 7,
            hour,
            minute,
          );
  }
}
