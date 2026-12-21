import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;

class ReminderService {
  // the single native object every call goes through
  static final _plugin = FlutterLocalNotificationsPlugin();

  // Android: the user-visible notification category (channel)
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

  // Shell and Courses both call init() at start: share one run.
  static Future<void>? _initRun;
  static Future<void> init() => _initRun ??= _init();

  static Future<void> _init() async {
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

      // Android 13+: runtime permission
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
      _ready = true;
    } catch (e) {
      // e.g. running in Chrome, where this plugin has no implementation
      debugPrint('ReminderService.init failed: $e');
    }
  }

  // Assignment 8 (2): can we actually send notifications right now?
  static Future<bool> isAllowed() async {
    if (!_ready) return false;
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      return await androidImpl.areNotificationsEnabled() ?? false;
    }
    return true; // iPhone: decided once at the first prompt
  }

  // Assignment 8 (2): where the user switches notifications back on
  static String get howToEnable {
    if (kIsWeb) {
      return 'Notifications only work on a phone or emulator, not in the browser.';
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'Notifications are off. Turn them on in Settings -> Notifications -> Campus Buddy KICT.';
    }
    return 'Notifications are off. Turn them on in Settings -> Apps -> Campus Buddy KICT -> Notifications.';
  }

  static Future<void> showNow(String title, String body) =>
      _plugin.show(id: 0, title: title, body: body,
          notificationDetails: _details);

  static Future<void> schedule(
      int id, String title, String body, DateTime when) async {
    if (!when.isAfter(DateTime.now())) return; // past = no-op
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  // Assignment 8 (1): repeats every day at hour:minute
  static Future<void> scheduleDaily(
      int id, String title, String body, int hour, int minute) async {
    final now = tz.TZDateTime.now(tz.local);
    var first =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!first.isAfter(now)) first = first.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: first,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // = every day
    );
  }

  static Future<void> cancel(int id) => _plugin.cancel(id: id);
}
