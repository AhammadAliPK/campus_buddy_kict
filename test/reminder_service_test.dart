import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('uses the real weekday and Kuala Lumpur wall time', () {
    final cases = [
      (DateTime.utc(2026, 12, 14, 0), DateTime.utc(2026, 12, 14, 1)),
      (DateTime.utc(2026, 12, 14, 2), DateTime.utc(2026, 12, 21, 1)),
      (DateTime.utc(2026, 12, 13, 15), DateTime.utc(2026, 12, 14, 1)),
    ];
    for (final (after, expected) in cases) {
      final time = ReminderService.nextClass('Monday', '09:00-10:30', after);
      expect(time?.toUtc(), expected);
    }
    expect(ReminderService.nextClass('Monday', 'TBA', cases.first.$1), isNull);
    expect(ReminderService.parseTime('09:70'), isNull);
    expect(
      ReminderService.courseId('csci 4311'),
      ReminderService.courseId('CSCI 4311'),
    );
  });

  test('sends immediate, scheduled, and cancel calls to Android', () async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    var notificationsEnabled = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'initialize' => true,
        'areNotificationsEnabled' => notificationsEnabled,
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await ReminderService.showNow(
      'Campus Buddy KICT',
      'Notifications are working!',
    );
    final scheduled = await ReminderService.schedule(
      id: 999,
      title: 'Scheduled test',
      body: 'A test class reminder',
      when: DateTime.now().add(const Duration(minutes: 1)),
    );
    await ReminderService.cancel(999);
    expect(scheduled, isTrue);
    expect(calls.map((call) => call.method), [
      'initialize',
      'show',
      'areNotificationsEnabled',
      'zonedSchedule',
      'cancel',
    ]);
    expect(calls.last.arguments['id'], 999);

    expect(await ReminderService.scheduleDailyFajr('05:41'), isTrue);
    expect(calls.last.method, 'zonedSchedule');
    expect(calls.last.arguments['id'], ReminderService.fajrId);
    expect(calls.last.arguments['title'], 'Fajr at 05:41');
    expect(
      calls.last.arguments['matchDateTimeComponents'],
      DateTimeComponents.time.index,
    );

    notificationsEnabled = false;
    await expectLater(
      ReminderService.scheduleDailyFajr('05:41'),
      throwsA(isA<ReminderPermissionDenied>()),
    );
    expect(calls.last.method, 'areNotificationsEnabled');
  });
}
