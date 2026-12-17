import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_buddy_kict/screens/courses_screen.dart';
import 'package:campus_buddy_kict/services/reminder_preferences.dart';
import 'package:campus_buddy_kict/services/reminder_schedule.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class ScheduleCall {
  const ScheduleCall({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
  });

  final int id;
  final String title;
  final String body;
  final DateTime scheduledAt;
}

class FakeReminderScheduler implements ReminderScheduler {
  bool permissionGranted = true;
  Object? permissionError;
  Object? scheduleError;
  Object? cancelError;

  int permissionRequests = 0;
  final List<ScheduleCall> scheduled = [];
  final List<int> cancelled = [];
  final Set<int> active = {};

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    final error = permissionError;
    if (error != null) {
      throw error;
    }
    return permissionGranted;
  }

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
  }) async {
    final error = scheduleError;
    if (error != null) {
      throw error;
    }
    scheduled.add(
      ScheduleCall(id: id, title: title, body: body, scheduledAt: scheduledAt),
    );
    active.add(id);
  }

  @override
  Future<void> cancel(int id) async {
    final error = cancelError;
    if (error != null) {
      throw error;
    }
    cancelled.add(id);
    active.remove(id);
  }
}

class FakeReminderPreferences implements ReminderPreferences {
  FakeReminderPreferences([Set<String>? initial])
    : stored = Set.of(initial ?? const <String>{});

  Set<String> stored;
  bool failLoad = false;
  bool failSave = false;
  int loadCalls = 0;
  int saveCalls = 0;

  @override
  Future<Set<String>> loadEnabledCodes() async {
    loadCalls++;
    if (failLoad) {
      throw Exception('load failed');
    }
    return Set.of(stored);
  }

  @override
  Future<void> saveEnabledCodes(Set<String> codes) async {
    saveCalls++;
    if (failSave) {
      throw Exception('save failed');
    }
    stored = Set.of(codes);
  }
}

Future<void> pumpCourses(
  WidgetTester tester, {
  required FakeReminderScheduler scheduler,
  required FakeReminderPreferences preferences,
  DateTime? now,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: CoursesScreen(
        reminders: scheduler,
        reminderPreferences: preferences,
        now: () => now ?? DateTime.utc(2026, 12, 14, 7),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder rowBell(String code, String tooltip) {
  return find.descendant(
    of: find.ancestor(of: find.text(code), matching: find.byType(ListTile)),
    matching: find.byTooltip(tooltip),
  );
}

Finder rowIcon(String code, IconData icon) {
  return find.descendant(
    of: find.ancestor(of: find.text(code), matching: find.byType(ListTile)),
    matching: find.byIcon(icon),
  );
}

void main() {
  testWidgets('bell schedules a weekly reminder and persists the course code', (
    tester,
  ) async {
    final scheduler = FakeReminderScheduler();
    final preferences = FakeReminderPreferences();
    await pumpCourses(tester, scheduler: scheduler, preferences: preferences);

    expect(find.byIcon(Icons.notifications_active), findsNothing);
    await tester.tap(rowBell('CSCI 4311', 'Set class reminder'));
    await tester.pumpAndSettle();

    expect(scheduler.permissionRequests, 1);
    expect(scheduler.scheduled, hasLength(1));
    final call = scheduler.scheduled.single;
    expect(call.id, reminderNotificationId('CSCI 4311'));
    expect(call.title, 'CSCI 4311 starts soon');
    expect(call.body, contains('Mobile Application Development'));
    expect(call.body, contains('starts in 15 minutes'));
    expect(call.scheduledAt, DateTime.utc(2026, 12, 14, 8, 45));
    expect(preferences.stored, {'CSCI 4311'});
    expect(rowIcon('CSCI 4311', Icons.notifications_active), findsOneWidget);
    expect(rowBell('CSCI 4311', 'Turn off class reminder'), findsOneWidget);
    expect(find.text('Reminder set for CSCI 4311.'), findsOneWidget);
  });

  testWidgets('denied permission leaves reminder off and schedules nothing', (
    tester,
  ) async {
    final scheduler = FakeReminderScheduler()..permissionGranted = false;
    final preferences = FakeReminderPreferences();
    await pumpCourses(tester, scheduler: scheduler, preferences: preferences);

    await tester.tap(rowBell('CSCI 4311', 'Set class reminder'));
    await tester.pumpAndSettle();

    expect(scheduler.scheduled, isEmpty);
    expect(preferences.stored, isEmpty);
    expect(rowIcon('CSCI 4311', Icons.notifications_active), findsNothing);
    expect(find.textContaining('permission was denied'), findsOneWidget);
  });

  testWidgets('invalid start time shows a message before asking permission', (
    tester,
  ) async {
    final scheduler = FakeReminderScheduler();
    final preferences = FakeReminderPreferences();
    await pumpCourses(tester, scheduler: scheduler, preferences: preferences);

    await tester.tap(find.byTooltip('Add course'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'TEST 1010');
    await tester.enterText(find.byType(TextFormField).at(1), 'No Time');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('TEST 1010'),
      300,
      scrollable: find.byType(Scrollable).last,
    );

    await tester.tap(rowBell('TEST 1010', 'Set class reminder'));
    await tester.pumpAndSettle();

    expect(scheduler.permissionRequests, 0);
    expect(scheduler.scheduled, isEmpty);
    expect(preferences.stored, isEmpty);
    expect(
      find.text(
        'Add a valid start time (e.g. 09:00–10:30) to set a reminder for '
        'TEST 1010.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('turning a restored reminder off cancels it and persists', (
    tester,
  ) async {
    final scheduler = FakeReminderScheduler();
    final preferences = FakeReminderPreferences({'CSCI 4311'});
    await pumpCourses(tester, scheduler: scheduler, preferences: preferences);

    expect(rowIcon('CSCI 4311', Icons.notifications_active), findsOneWidget);
    expect(scheduler.scheduled, isEmpty);

    await tester.tap(rowBell('CSCI 4311', 'Turn off class reminder'));
    await tester.pumpAndSettle();

    expect(scheduler.cancelled, [reminderNotificationId('CSCI 4311')]);
    expect(scheduler.active, isEmpty);
    expect(preferences.stored, isEmpty);
    expect(rowIcon('CSCI 4311', Icons.notifications_active), findsNothing);
    expect(find.text('Reminder turned off for CSCI 4311.'), findsOneWidget);
  });

  testWidgets('removing a course cancels its reminder and UNDO restores it', (
    tester,
  ) async {
    final scheduler = FakeReminderScheduler();
    final preferences = FakeReminderPreferences();
    await pumpCourses(tester, scheduler: scheduler, preferences: preferences);

    await tester.tap(rowBell('CSCI 1301', 'Set class reminder'));
    await tester.pumpAndSettle();
    final id = reminderNotificationId('CSCI 1301');
    expect(preferences.stored, {'CSCI 1301'});
    expect(scheduler.scheduled, hasLength(1));

    await tester.drag(find.text('CSCI 1301'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.text('CSCI 1301'), findsNothing);
    expect(find.text('UNDO'), findsOneWidget);
    expect(scheduler.cancelled, [id]);
    expect(scheduler.active, isNot(contains(id)));
    expect(preferences.stored, isEmpty);

    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();

    expect(find.text('CSCI 1301'), findsOneWidget);
    expect(scheduler.scheduled, hasLength(2));
    expect(scheduler.scheduled.last.id, id);
    expect(scheduler.active, contains(id));
    expect(preferences.stored, {'CSCI 1301'});
    expect(rowIcon('CSCI 1301', Icons.notifications_active), findsOneWidget);
  });

  testWidgets(
    'editing an enabled reminder cancels the old id and reschedules',
    (tester) async {
      final scheduler = FakeReminderScheduler();
      final preferences = FakeReminderPreferences({'CSCI 4311'});
      await pumpCourses(tester, scheduler: scheduler, preferences: preferences);

      await tester.tap(find.text('CSCI 4311'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit course'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'CSCI 4399');
      await tester.enterText(find.byType(TextFormField).at(2), '10:00–11:30');
      await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
      await tester.pumpAndSettle();

      expect(scheduler.cancelled, [reminderNotificationId('CSCI 4311')]);
      expect(scheduler.scheduled, hasLength(1));
      final call = scheduler.scheduled.single;
      expect(call.id, reminderNotificationId('CSCI 4399'));
      expect(call.title, 'CSCI 4399 starts soon');
      expect(call.scheduledAt, DateTime.utc(2026, 12, 14, 9, 45));
      expect(preferences.stored, {'CSCI 4399'});
      expect(find.text('CSCI 4399'), findsOneWidget);
      expect(find.text('CSCI 4311'), findsNothing);
      expect(rowIcon('CSCI 4399', Icons.notifications_active), findsOneWidget);
    },
  );

  testWidgets('editing a course with no reminder leaves reminders untouched', (
    tester,
  ) async {
    final scheduler = FakeReminderScheduler();
    final preferences = FakeReminderPreferences();
    await pumpCourses(tester, scheduler: scheduler, preferences: preferences);

    await tester.tap(find.text('CSCI 1301'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit course'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), '11:30–13:00');
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();

    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.cancelled, isEmpty);
    expect(preferences.stored, isEmpty);
    expect(preferences.saveCalls, 0);
    expect(find.byIcon(Icons.notifications_active), findsNothing);
    expect(find.text('CSCI 1301'), findsOneWidget);
  });

  testWidgets('startup restores icons and cleans stale reminder codes', (
    tester,
  ) async {
    final scheduler = FakeReminderScheduler();
    final preferences = FakeReminderPreferences({'CSCI 4311', 'OLD 9999'});
    await pumpCourses(tester, scheduler: scheduler, preferences: preferences);

    expect(preferences.loadCalls, 1);
    expect(preferences.stored, {'CSCI 4311'});
    expect(scheduler.cancelled, [reminderNotificationId('OLD 9999')]);
    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.permissionRequests, 0);
    expect(find.byIcon(Icons.notifications_active), findsOneWidget);
    expect(rowIcon('CSCI 4311', Icons.notifications_active), findsOneWidget);
  });

  testWidgets('scheduling failure keeps reminder off and reports an error', (
    tester,
  ) async {
    final scheduler = FakeReminderScheduler()
      ..scheduleError = Exception('plugin failed');
    final preferences = FakeReminderPreferences();
    await pumpCourses(tester, scheduler: scheduler, preferences: preferences);

    await tester.tap(rowBell('CSCI 4311', 'Set class reminder'));
    await tester.pumpAndSettle();

    expect(preferences.stored, isEmpty);
    expect(rowIcon('CSCI 4311', Icons.notifications_active), findsNothing);
    expect(find.text('Could not set reminder for CSCI 4311.'), findsOneWidget);
  });

  testWidgets('class starting within 15 minutes rolls to next week', (
    tester,
  ) async {
    final scheduler = FakeReminderScheduler();
    final preferences = FakeReminderPreferences();
    await pumpCourses(
      tester,
      scheduler: scheduler,
      preferences: preferences,
      now: DateTime.utc(2026, 12, 14, 8, 50),
    );

    await tester.tap(rowBell('CSCI 4311', 'Set class reminder'));
    await tester.pumpAndSettle();

    final call = scheduler.scheduled.single;
    expect(call.scheduledAt, DateTime.utc(2026, 12, 21, 8, 45));
    expect(
      find.text(
        'CSCI 4311 starts within 15 minutes. Reminder set for next week.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('preference save failure warns while keeping the reminder on', (
    tester,
  ) async {
    final scheduler = FakeReminderScheduler();
    final preferences = FakeReminderPreferences()..failSave = true;
    await pumpCourses(tester, scheduler: scheduler, preferences: preferences);

    await tester.tap(rowBell('CSCI 4311', 'Set class reminder'));
    await tester.pumpAndSettle();

    expect(scheduler.scheduled, hasLength(1));
    expect(preferences.stored, isEmpty);
    expect(rowIcon('CSCI 4311', Icons.notifications_active), findsOneWidget);
    expect(find.textContaining('could not be saved'), findsOneWidget);
  });

  testWidgets('startup preference load failure falls back to no reminders', (
    tester,
  ) async {
    final scheduler = FakeReminderScheduler();
    final preferences = FakeReminderPreferences({'CSCI 4311'})..failLoad = true;
    await pumpCourses(tester, scheduler: scheduler, preferences: preferences);

    expect(find.byIcon(Icons.notifications_active), findsNothing);
    expect(scheduler.cancelled, isEmpty);
    expect(scheduler.scheduled, isEmpty);
  });
}
