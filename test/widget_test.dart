import 'dart:convert';

import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/screens/courses_screen.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';
import 'package:campus_buddy_kict/screens/profile_screen.dart';
import 'package:campus_buddy_kict/services/course_store.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
// The shared_preferences package exposes its in-memory test double here.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('a photo returned by the camera replaces the profile avatar', (
    tester,
  ) async {
    final previous = ImagePickerPlatform.instance;
    final camera = _TestCamera();
    ImagePickerPlatform.instance = camera;
    addTearDown(() => ImagePickerPlatform.instance = previous);
    await tester.pumpWidget(
      const MaterialApp(home: ProfileScreen(isVisible: false)),
    );
    await tester.tap(find.text('Take profile photo'));
    await tester.pumpAndSettle();
    expect(camera.requestedSource, ImageSource.camera);
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar).last);
    expect(avatar.backgroundImage, isA<FileImage>());
  });

  testWidgets('the class bell explains how to enable denied notifications', (
    tester,
  ) async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => switch (call.method) {
        'initialize' => true,
        'pendingNotificationRequests' => <Object>[],
        'areNotificationsEnabled' => false,
        _ => null,
      },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      MaterialApp(home: CoursesScreen(store: _MemoryCourseStore())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Set class reminder').first);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Settings → Apps → Campus Buddy KICT'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.notifications_active), findsNothing);
  });

  testWidgets('swipe removes a course, Undo restores it, and Keep cancels', (
    tester,
  ) async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async =>
          call.method == 'pendingNotificationRequests' ? <Object>[] : true,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final store = _MemoryCourseStore();
    await tester.pumpWidget(MaterialApp(home: CoursesScreen(store: store)));
    await tester.pumpAndSettle();
    final normal = find.byKey(const ValueKey('CSCI 4340'));
    final enrolled = find.byKey(const ValueKey('CSCI 4311'));

    Future<void> swipeLeft(Finder row) async {
      final start = tester.getCenter(row) + const Offset(240, 0);
      await tester.dragFrom(start, const Offset(-550, 0));
      await tester.pumpAndSettle();
    }

    await swipeLeft(normal);
    expect(normal, findsNothing);
    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(normal, findsOneWidget);

    await swipeLeft(enrolled);
    expect(find.text('Remove enrolled course?'), findsOneWidget);
    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();
    expect(enrolled, findsOneWidget);

    await tester.longPress(find.text('CSCI 4340'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toggle favourite'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: normal, matching: find.byIcon(Icons.star)),
      findsOneWidget,
    );

    final handle = find.descendant(
      of: normal,
      matching: find.byIcon(Icons.drag_handle),
    );
    final drag = await tester.startGesture(tester.getCenter(handle));
    await tester.pump();
    await drag.moveBy(const Offset(0, -45));
    await tester.pump(const Duration(milliseconds: 250));
    await drag.moveBy(const Offset(0, -80));
    await tester.pump(const Duration(milliseconds: 250));
    await drag.up();
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(normal).dy,
      lessThan(tester.getTopLeft(enrolled).dy),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(MaterialApp(home: CoursesScreen(store: store)));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(normal).dy,
      lessThan(tester.getTopLeft(enrolled).dy),
    );
    expect(
      find.descendant(of: normal, matching: find.byIcon(Icons.star)),
      findsOneWidget,
    );

    await swipeLeft(normal);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(MaterialApp(home: CoursesScreen(store: store)));
    await tester.pumpAndSettle();
    expect(normal, findsNothing);
    expect(enrolled, findsOneWidget);
  });

  testWidgets('startup restores only reminders enabled in saved courses', (
    tester,
  ) async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final scheduled = <int>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'zonedSchedule') {
        scheduled.add(call.arguments['id'] as int);
      }
      return switch (call.method) {
        'initialize' || 'areNotificationsEnabled' => true,
        'pendingNotificationRequests' => <Object>[],
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final store = _MemoryCourseStore([
      sampleCourses[0].copyWith(reminderOn: true),
      sampleCourses[1],
    ]);
    await tester.pumpWidget(MaterialApp(home: CoursesScreen(store: store)));
    await tester.pumpAndSettle();
    expect(scheduled, [ReminderService.courseId(sampleCourses[0].code)]);
    expect(find.byTooltip('Cancel reminder'), findsOneWidget);

    await tester.tap(find.byTooltip('Cancel reminder'));
    await tester.pumpAndSettle();
    expect((await store.load([])).first.reminderOn, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(MaterialApp(home: CoursesScreen(store: store)));
    await tester.pumpAndSettle();
    expect(scheduled, hasLength(1));
    expect(find.byTooltip('Cancel reminder'), findsNothing);
  });

  testWidgets('pull refresh retries the API and a right swipe pins a row', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    var requests = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const MaterialApp(home: PrayerScreen()));
        await tester.pumpAndSettle();
        expect(find.text('10:00'), findsOneWidget);

        await tester.drag(find.byType(ListView), const Offset(0, 300));
        await tester.pumpAndSettle();
        expect(find.textContaining('Could not load times'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(requests, 3);
        expect(find.text('11:00'), findsOneWidget);

        final prayer = find.byKey(const ValueKey('Fajr'));
        await tester.dragFrom(
          tester.getCenter(prayer) - const Offset(230, 0),
          const Offset(530, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('Pinned for today'), findsOneWidget);
        expect(
          tester.getTopLeft(prayer).dy,
          lessThan(tester.getTopLeft(find.text('Imsak')).dy),
        );
      },
      () => MockClient((_) async {
        requests++;
        if (requests == 2) return http.Response('', 503);
        return http.Response(
          jsonEncode({
            'data': {
              'timings': {'Fajr': requests == 1 ? '10:00' : '11:00'},
              'date': {
                'gregorian': {'date': '14-12-2026'},
              },
            },
          }),
          200,
        );
      }),
    );
  });

  testWidgets('double-tap changes the profile ring colour', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    final avatar = find.byType(CircleAvatar).first;
    expect(tester.widget<CircleAvatar>(avatar).backgroundColor, Colors.teal);
    await tester.tap(avatar);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(avatar);
    await tester.pumpAndSettle();
    expect(tester.widget<CircleAvatar>(avatar).backgroundColor, Colors.amber);
  });

  testWidgets('offline map bundles a decodable image and supports zoom', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MapViewerScreen()));
    await tester.runAsync(() async {
      final image = tester.widget<Image>(find.byType(Image));
      final configuration = createLocalImageConfiguration(
        tester.element(find.byType(Image)),
      );
      await precacheImage(
        image.image,
        tester.element(find.byType(Image)),
        onError: (error, _) {
          fail('Could not load the offline map for $configuration: $error');
        },
      );
    });
    await tester.pumpAndSettle();
    expect(
      tester.widget<InteractiveViewer>(find.byType(InteractiveViewer)).maxScale,
      5,
    );
    final map = find.byType(Image);
    double mapWidth() => tester.getTopRight(map).dx - tester.getTopLeft(map).dx;
    final originalWidth = mapWidth();
    final center = tester.getCenter(map);
    final left = await tester.startGesture(
      center - const Offset(40, 0),
      pointer: 1,
    );
    final right = await tester.startGesture(
      center + const Offset(40, 0),
      pointer: 2,
    );
    await left.moveBy(const Offset(-50, 0));
    await right.moveBy(const Offset(50, 0));
    await tester.pump();
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    expect(mapWidth(), greaterThan(originalWidth));
    expect(tester.takeException(), isNull);
  });
}

class _TestCamera extends ImagePickerPlatform {
  ImageSource? requestedSource;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    requestedSource = source;
    return XFile('assets/Artanis.jpg');
  }
}

class _MemoryCourseStore extends CourseStore {
  _MemoryCourseStore([this._courses]);

  List<Course>? _courses;

  @override
  Future<List<Course>> load(List<Course> initialCourses) async =>
      List.of(_courses ??= initialCourses);

  @override
  Future<void> save(List<Course> courses) async {
    _courses = List.of(courses);
  }
}
