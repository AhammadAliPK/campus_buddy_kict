import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Schedules and shows the app's local notifications (class reminders and
/// the daily Fajr reminder).
class ReminderService {
  const ReminderService._();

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
  static Future<void>? _initFuture;

  /// Initialises the plugin, timezone data and notification permission once.
  static Future<void> init() {
    if (_ready) return Future.value();
    return _initFuture ??= _init().whenComplete(() => _initFuture = null);
  }

  static Future<void> _init() async {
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

      // Android 13+: runtime permission.
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidImpl?.requestNotificationsPermission();

      _ready = true;
    } catch (e) {
      debugPrint('ReminderService: init failed — $e');
    }
  }

  /// Returns true when notifications are allowed, prompting the user once if
  /// they have not decided yet.
  static Future<bool> ensurePermission() async {
    await init();

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (android == null) return true;
        if (await android.areNotificationsEnabled() ?? false) return true;
        return await android.requestNotificationsPermission() ?? false;
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        if (ios == null) return true;
        final current = await ios.checkPermissions();
        if (current?.isEnabled ?? false) return true;
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
    } catch (e) {
      debugPrint('ReminderService: permission check failed — $e');
      return false;
    }

    return true;
  }

  /// Where the student must go to turn notifications back on.
  static String get permissionInstructions {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'Settings -> Apps -> Campus Buddy KICT -> Notifications';
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'Settings -> Notifications -> Campus Buddy KICT';
    }
    return 'your device settings';
  }

  /// Shows a notification immediately.
  static Future<void> showNow(String title, String body) async {
    await init();
    await _plugin.show(
      id: 0,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }

  /// Schedules a one-off notification at [when].
  static Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime when,
  ) async {
    if (!when.isAfter(DateTime.now())) return; // past = no-op
    await init();

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// Schedules a notification that repeats every day at [hour]:[minute].
  static Future<void> scheduleDaily(
    int id,
    String title,
    String body, {
    required int hour,
    required int minute,
  }) async {
    await init();

    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!next.isAfter(now)) {
      next = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        hour,
        minute,
      );
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: next,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Cancels the notification with [id].
  static Future<void> cancel(int id) async {
    await init();
    await _plugin.cancel(id: id);
  }

  /// Whether a notification with [id] is currently scheduled.
  static Future<bool> isScheduled(int id) async {
    try {
      await init();
      final pending = await _plugin.pendingNotificationRequests();
      return pending.any((request) => request.id == id);
    } catch (e) {
      debugPrint('ReminderService: pending check failed — $e');
      return false;
    }
  }
}
