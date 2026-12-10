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
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentSound: true,
    ),
  );

  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));
    } catch (_) {
      // Timezone DB is pure Dart; this should not fail, but never let
      // init crash the app (or widget tests) before native setup runs.
    }
    try {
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
    } catch (_) {
      // Unsupported platform or widget-test env (no native plugin):
      // notifications simply stay unavailable, the app still runs.
    } finally {
      _ready = true;
    }
  }

  static Future<void> showNow(String title, String body) =>
      _plugin.show(id: 0, title: title, body: body,
          notificationDetails: _details);

  static Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime when, {
    DateTimeComponents? matchComponents,
  }) async {
    // One-shot reminders in the past are a quiet no-op.
    // Repeating reminders (matchComponents != null) always schedule —
    // the OS fires them at the next matching time.
    if (matchComponents == null && !when.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: matchComponents,
    );
  }

  static Future<void> cancel(int id) => _plugin.cancel(id: id);

  /// True when the OS will actually show our notifications.
  /// Used for the permission-denied SnackBar (never fail silently).
  static Future<bool> areNotificationsEnabled() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final androidEnabled = await androidImpl?.areNotificationsEnabled();
    if (androidEnabled != null) return androidEnabled;

    final iosImpl = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final iosPerms = await iosImpl?.checkPermissions();
    if (iosPerms != null) return iosPerms.isEnabled;

    final macImpl = _plugin.resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin>();
    final macPerms = await macImpl?.checkPermissions();
    if (macPerms != null) return macPerms.isEnabled;

    // Web / desktop fallback: assume enabled.
    return true;
  }
}
