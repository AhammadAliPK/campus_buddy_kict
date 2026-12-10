// <- ADD — the whole file is new
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;              // <- ADD
import 'package:timezone/data/latest_all.dart' as tzdata; 

class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();
   static const _channel = AndroidNotificationDetails(   // <- ADD
    'campus_buddy_kict_reminders',
    'Class reminders',
    channelDescription: 'Reminders before your classes start',
    importance: Importance.high,
    priority: Priority.high,
  );                                                    // <- ADD
  static const _details = NotificationDetails(          // <- ADD
    android: _channel,
    iOS: DarwinNotificationDetails(
      presentBanner: true,
      presentSound: true,
    ),
  );               

   static bool _ready = false;                           // <- ADD
  static Future<void> init() async {                    // <- ADD
    if (_ready) return;
    tzdata.initializeTimeZones();                           // <- ADD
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
  static Future<void> showNow(String title, String body) =>   // <- ADD
      _plugin.show(id: 0, title: title, body: body,
          notificationDetails: _details);                            
  
   static Future<void> schedule(int id, String title,        // <- ADD
      String body, DateTime when) async {                   // <- ADD
    if (!when.isAfter(DateTime.now())) return; // past = no-op
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }                                                         // <- ADD
  static Future<void> cancel(int id) =>                     // <- ADD
      _plugin.cancel(id: id);                               // <- ADD
}
