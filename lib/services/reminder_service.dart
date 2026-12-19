// <- ADD (Week 10) — the whole file is new
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz; // Step 9
import 'package:timezone/data/latest_all.dart' as tzdata; // Step 9

class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  // Step 4: what a notification looks like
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

  // Step 5: ask permission, set up once
  static bool _ready = false;

  // ← CHANGED (Week 11 homework 2): everyone who calls init() gets the SAME
  // future, so it runs once and anyone can `await` it. The Courses tab
  // restores its bells at app start, maybe before the shell's init() call
  // has finished — scheduling then would hit the unset timezone
  // (LateInitializationError). Now schedule() simply waits for it.
  static Future<void>? _initFuture;
  static Future<void> init() => _initFuture ??= _init();

  // throws instead of failing silently when notifications can't work here
  static Future<void> _ensureReady() async {
    await init();
    if (!_ready) throw StateError("Notifications aren't available here");
  }

  static Future<void> _init() async {
    // try/catch (not in the lab): on a platform the plugin can't run on
    // (Windows desktop, widget tests) the app should still start
    try {
      tzdata.initializeTimeZones(); // Step 9
      tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur')); // Step 9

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
    } catch (e) {
      debugPrint('ReminderService: notifications unavailable — $e');
    }
  }

  // Step 6: show a notification right now
  static Future<void> showNow(String title, String body) async {
    await _ensureReady(); // ← NEW (Week 11 HW 2)
    await _plugin.show(
      id: 0,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }

  // Step 10: schedule one for later, and its twin cancel()
  static Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime when,
  ) async {
    if (!when.isAfter(DateTime.now())) return; // past = no-op
    await _ensureReady(); // ← NEW (Week 11 HW 2)
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  static Future<void> cancel(int id) async {
    await init(); // ← NEW (Week 11 HW 2)
    if (!_ready) return; // nothing can have been scheduled here
    await _plugin.cancel(id: id);
  }

  // <- ADD (homework 1): the same notification EVERY day at hour:minute.
  // matchDateTimeComponents: time = "repeat whenever the clock shows this
  // time", so the date part only decides the first one (today or tomorrow).
  static Future<void> scheduleDaily(
    int id,
    String title,
    String body,
    int hour,
    int minute,
  ) async {
    await _ensureReady(); // ← NEW (Week 11 HW 2)
    final now = tz.TZDateTime.now(tz.local);
    var first = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!first.isAfter(now)) first = first.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: first,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // daily
    );
  }

  // <- ADD (homework 2): null = notifications will show. Otherwise a
  // message saying what's wrong and how to fix it — so the app never
  // fails silently.
  static Future<String?> problem() async {
    await init(); // ← NEW (Week 11 HW 2)
    if (!_ready) return "Notifications aren't available on this device.";
    const off = 'Notifications are off for Campus Buddy KICT. Switch them on: ';

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      if (await android.areNotificationsEnabled() ?? false) return null;
      // Android may still show its "Allow?" dialog again (not after the
      // second "Don't allow") — try once before sending them to Settings
      if (await android.requestNotificationsPermission() ?? false) return null;
      return '${off}Settings → Apps → Campus Buddy KICT → Notifications';
    }

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      final perms = await ios.checkPermissions();
      if (perms?.isEnabled ?? false) return null;
      // iOS never asks twice — Settings is the only way back
      return '${off}Settings → Notifications → Campus Buddy KICT';
    }
    return null; // other platforms have no permission switch
  }
}
