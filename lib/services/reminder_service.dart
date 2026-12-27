import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata; // Step 9
import 'package:timezone/timezone.dart' as tz; // Step 9

/// Week 10 — local notifications: show now, schedule for later, cancel.
///
/// Known limitation (also in the README): some phones (Xiaomi, Huawei, ...)
/// kill swiped-away apps hard enough that scheduled reminders never arrive.
class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin(); // Step 3

  // Step 4 — what a notification looks like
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

  /// Extra: the payload of the notification the user tapped. The shell
  /// listens to this and jumps to the matching tab.
  static final tapped = ValueNotifier<String?>(null);

  // Step 5 — ask permission, set up once
  // Week 11 — keep the Future, so the shell and the Courses screen can both
  // call init() at start-up and share one setup (and one permission popup).
  static Future<void>? _setup;
  static Future<void> init() => _setup ??= _init();

  static Future<void> _init() async {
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
      // the user tapped a notification while the app was running
      onDidReceiveNotificationResponse: (r) => tapped.value = r.payload,
    );
    // Android 13+: runtime permission
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImpl?.requestNotificationsPermission();

    // the user tapped a notification while the app was CLOSED
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      tapped.value = launch!.notificationResponse?.payload;
    }
  }

  // Step 6 — show a notification right now
  static Future<void> showNow(String title, String body) => _plugin.show(
    id: 0,
    title: title,
    body: body,
    notificationDetails: _details,
  );

  /// Step 10 — fire at [when]. A time in the past is a quiet no-op.
  /// [repeat] is the handout §4c extra: DateTimeComponents.time repeats it
  /// every day, DateTimeComponents.dayOfWeekAndTime every week.
  static Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime when, {
    DateTimeComponents? repeat,
    String? payload,
  }) async {
    if (!when.isAfter(DateTime.now())) return; // past = no-op
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: repeat,
      payload: payload,
    );
  }

  static Future<void> cancel(int id) => _plugin.cancel(id: id); // Step 10

  /// Assignment 8 HW2 — has the user allowed notifications?
  static Future<bool> isAllowed() async {
    await init();
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.areNotificationsEnabled() ?? false;
    }
    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final options = await ios?.checkPermissions();
      return options?.isEnabled ?? false;
    }
    return true;
  }

  /// Assignment 8 HW2 — where to switch notifications back on.
  static String get settingsPath => Platform.isIOS
      ? 'Settings → Notifications → Campus Buddy KICT'
      : 'Settings → Apps → Campus Buddy KICT → Notifications';

  /// A stable id per (course, weekday). String.hashCode is not promised to
  /// stay the same between runs, so we make our own number.
  /// Always 1000+ so it never clashes with the test ids (0, 999) or Fajr (1).
  static int idFor(String code, int weekday) {
    var h = 0;
    for (final c in code.codeUnits) {
      h = (h * 31 + c) % 100000;
    }
    return 1000 + h * 10 + weekday;
  }
}
