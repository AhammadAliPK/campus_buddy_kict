import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;

class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin(); // our one connection to the phone's notification system. Every show, schedule and cancel uses this same object
  
  static const _channel = AndroidNotificationDetails(       // the Android settings for our notifications
    'campus_buddy_kict_reminders',                          // channel ID: a hidden name Android uses to group our notifications, which Users will never see
    'Class reminders',                                      // channel name: what the user sees in Settings > Apps > Campus Buddy > Notifications
    channelDescription: 'Reminders before your classes start', // a short sentence shown under the channel name in Settings
    importance: Importance.high,                            // high = the notification pops down from the top of the screen with a sound. Low = it hides quietly in the notification bar
    priority: Priority.high,                                // the same idea for older Android phones (before Android 8)
  );                                                        

  static const _details = NotificationDetails(              // the full style package that show() and zonedSchedule() will use
    android: _channel,                                      // on Android, use the channel settings made above
    iOS: DarwinNotificationDetails(                         // the settings for iPhone (Apple calls its system "Darwin")
      presentBanner: true,                                  // iPhone: still show the popup even if the app is open
      presentSound: true,                                   // iPhone: play the notification sound
    ),                                                     
  );                                                       

  static bool _ready = false;                              // remembers if init() already ran

  static Future<void> init() async {
    if (_ready) return;                                    // already set up → return/do nothing (no double init)
    tzdata.initializeTimeZones();                              // load the world's timezone list
    tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));  // "local time" = Malaysia
    const android = AndroidInitializationSettings('@mipmap/ic_launcher'); // use the app's own icon (ic_launcher) as the small notification icon
    const ios = DarwinInitializationSettings(              // iPhone setup: what permissions to ask for
      requestAlertPermission: true,                        // ask to show popups
      requestBadgePermission: true,                        // ask to show the red number on the app icon
      requestSoundPermission: true,                        // ask to play sounds
    );
    await _plugin.initialize(                              // switch on the plugin with the setups above. await = wait until it finishes before the next line
      settings: const InitializationSettings(android: android, iOS: ios),   // bundle both setups together and hand them to the plugin
    );

    // Android 13+: runtime permission (newer Android needs the app to ASK before showing notifications)
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<        // get the Android-only part of the plugin, because only Android has this permission function
        AndroidFlutterLocalNotificationsPlugin>();         // the type we want: the Android version of the plugin (null on iPhone)
    await androidImpl?.requestNotificationsPermission();   // show the "Allow Campus Buddy KICT to send notifications?" popup; ?. = skip on iPhone

    _ready = true;                                         // remember that setup is done, so the next init() call stops at the first if
  }

    static Future<void> showNow(String title, String body) =>
      _plugin.show(id: 0, title: title, body: body,        // ask the plugin to show a notification now. id 0 = its number. Reusing 0 means a new one replaces the old one instead of stacking  
          notificationDetails: _details);                  // use the style package from Step 4 (channel, sound, popup)

  static Future<void> schedule(int id, String title,       // a function to plan a notification for later. id = its number (so we can cancel it later), title = bold top line
      String body, DateTime when) async {                  // body = the message
    if (!when.isAfter(DateTime.now())) return;             // if the time is NOT in the future (already passed), stop here. The plugin crashes if you schedule a past time
    await _plugin.zonedSchedule(                           // ask the plugin to plan the notification for a set time
      id: id,                                              // your number for this reminder (to cancel it later)
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),   // convert our normal DateTime into a timezone-aware time (Malaysia). The plugin only accepts this TZDateTime type
      notificationDetails: _details,                       // use the same style as Step 4 (channel, popup, sound)
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, // "inexact" = Android may deliver it a little late to save battery, and it doesn't need the special exact-alarm permission. "AllowWhileIdle" = still fire even if the phone is asleep
    );
  }

  static Future<void> cancel(int id) =>                    // a function to remove a planned notification. Needs the same id we used in schedule()
      _plugin.cancel(id: id);                              // tell the plugin to delete the planned notification with this number. Without this, a turned-off reminder would still pop up
}