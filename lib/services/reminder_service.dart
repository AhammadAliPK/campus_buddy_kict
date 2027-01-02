import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;

/// Week 10: local notifications — show one now, schedule one later, cancel.
/// Everything is static, so screens just call ReminderService.init() etc.
///
/// Known limitation (teaching app): some phones (Xiaomi, Huawei, ...) kill
/// scheduled reminders when the app is swiped away from recents.
class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  // Android 8+: every notification belongs to a user-visible channel.
  static const _channel = AndroidNotificationDetails(
    'campus_buddy_kict_reminders',
    'Class reminders',
    channelDescription: 'Reminders before your classes start',
    importance: Importance.high, // heads-up banner + sound
    priority: Priority.high,
  );

  static const _details = NotificationDetails(
    android: _channel,
    // iOS has no channels; these decide what shows while the app is open.
    iOS: DarwinNotificationDetails(
      presentBanner: true,
      presentSound: true,
    ),
  );

  static bool _ready = false;
  static Future<void>? _starting;

  /// Safe to call from anywhere, any number of times: the first call does
  /// the work, later calls wait for that same work to finish.
  static Future<void> init() => _starting ??= _init();

  static Future<void> _init() async {
    if (_ready) return;
    // The scheduler speaks TZDateTime: load the zones, pin Kuala Lumpur.
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
      );

      // Android 13+: runtime permission (POST_NOTIFICATIONS).
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
    } catch (_) {
      // No notification plugin here (widget tests, desktop/web): the app
      // keeps working, it just can't notify.
      return;
    }

    _ready = true;
  }

  static Future<void> showNow(String title, String body) => _plugin.show(
      id: 0, title: title, body: body, notificationDetails: _details);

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

  /// Homework 1: fire every day at hour:minute (Malaysia time).
  /// matchDateTimeComponents.time = "repeat whenever the clock shows this".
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
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancel(int id) => _plugin.cancel(id: id);

  /// Homework 2: can we actually show notifications right now?
  /// (The user may have tapped "Don't allow", or revoked it in Settings.)
  static Future<bool> notificationsAllowed() async {
    await init();
    if (!_ready) return false; // no plugin on this platform
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.areNotificationsEnabled() ?? false;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return (await ios.checkPermissions())?.isEnabled ?? false;
      }
    } catch (_) {
      return false;
    }
    return true;
  }

  /// Where the user switches notifications back on, for the SnackBar.
  static String get enableHelp => defaultTargetPlatform == TargetPlatform.iOS
      ? 'Settings → Notifications → Campus Buddy KICT'
      : 'Settings → Apps → Campus Buddy KICT → Notifications';

  /// Homework 2: never fail silently. True = allowed; false = a SnackBar
  /// telling the user how to switch notifications on has been shown.
  static Future<bool> ensureAllowed(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context); // grab before the await
    if (await notificationsAllowed()) return true;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Notifications are off — turn them on in $enableHelp'),
        duration: const Duration(seconds: 6),
      ));
    return false;
  }
}
