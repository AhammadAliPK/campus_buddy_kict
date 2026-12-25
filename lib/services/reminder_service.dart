import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class ReminderService {
  static const fajrId = 1;
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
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
    if (_initialized) return;
    final initialization = _initialization ??= _initialize();
    try {
      await initialization;
      _initialized = true;
    } finally {
      if (identical(_initialization, initialization)) _initialization = null;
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
    DateTimeComponents? repeat,
  }) async {
    await init();
    await _permissionRequest;
    if (!await _notificationsAllowed()) throw const ReminderPermissionDenied();
    if (!when.isAfter(DateTime.now())) return false;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, campusLocation),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: repeat,
    );
    return true;
  }

  static Future<bool> _notificationsAllowed() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) return await android.areNotificationsEnabled() == true;

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final permissions = await ios?.checkPermissions();
    return permissions != null &&
        (permissions.isEnabled || permissions.isProvisionalEnabled);
  }

  static Future<bool> scheduleDailyFajr(String time) async {
    final clock = parseTime(time);
    if (clock == null) return false;
    final (hour, minute) = clock;
    final now = tz.TZDateTime.now(campusLocation);
    var when = tz.TZDateTime(
      campusLocation,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!when.isAfter(now)) {
      when = tz.TZDateTime(
        campusLocation,
        now.year,
        now.month,
        now.day + 1,
        hour,
        minute,
      );
    }
    return schedule(
      id: fajrId,
      title: 'Fajr at $time',
      body: 'Daily Fajr prayer reminder',
      when: when,
      repeat: DateTimeComponents.time,
    );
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

class ReminderPermissionDenied implements Exception {
  const ReminderPermissionDenied();

  String get message => defaultTargetPlatform == TargetPlatform.iOS
      ? 'Turn on notifications in Settings → Notifications → Campus Buddy KICT.'
      : 'Turn on notifications in Settings → Apps → Campus Buddy KICT → Notifications.';
}
