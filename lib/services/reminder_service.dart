import 'dart:async';
import 'package:flutter/foundation.dart';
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
      presentBanner: true,
      presentSound: true,
    ),
  );

  static bool _ready = false;

  // Web only: browsers cannot schedule, so we count down ourselves
  static final Map<int, Timer> _webTimers = {};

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

  // HW 2: from here
  
  static Future<bool> hasPermission() async {
    await init();
    if (kIsWeb) {
      final web = _plugin.resolvePlatformSpecificImplementation<
          WebFlutterLocalNotificationsPlugin>();
      return await web?.requestNotificationsPermission() ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return (await ios?.checkPermissions())?.isEnabled ?? false;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.areNotificationsEnabled() ?? false;
  }

  // Tells the user where to switch notifications back on
  static String get deniedMessage {
    if (kIsWeb) {
      return 'Notifications are off. Allow them for this site in your browser.';
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'Notifications are off. Turn on: '
          'Settings -> Notifications -> Campus Buddy KICT';
    }
    return 'Notifications are off. Turn on: '
        'Settings -> Apps -> Campus Buddy KICT -> Notifications';
  }
  // HW 2: to here

  static Future<void> showNow(String title, String body) async {
    if (kIsWeb && !await hasPermission()) return;
    await _plugin.show(id: 0, title: title, body: body,
        notificationDetails: _details);
  }

  static Future<void> schedule(int id, String title,
      String body, DateTime when) async {
    if (!when.isAfter(DateTime.now())) return; 

    if (kIsWeb) {
      _webTimers.remove(id)?.cancel();
      _webTimers[id] = Timer(when.difference(DateTime.now()), () {
        _webTimers.remove(id);
        _plugin.show(id: id, title: title, body: body,
            notificationDetails: _details);
      });
      return;
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  // HW 1:  from here
  
  static Future<void> scheduleDaily(int id, String title,
      String body, int hour, int minute) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(
        tz.local, now.year, now.month, now.day, hour, minute);
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));

    if (kIsWeb) {
      _webTimers.remove(id)?.cancel();
      _webTimers[id] = Timer(when.difference(now), () {
        _plugin.show(id: id, title: title, body: body,
            notificationDetails: _details);
        scheduleDaily(id, title, body, hour, minute); 
      });
      return;
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: when,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // same time every day
    );
  }
  // HW 1: to here

  static Future<void> cancel(int id) async {
    _webTimers.remove(id)?.cancel();
    await _plugin.cancel(id: id);
  }
}