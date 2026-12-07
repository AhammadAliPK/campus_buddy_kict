import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_buddy_kict/main.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/screens/courses_screen.dart';

void main() {
  testWidgets('App shell opens on Home with four tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CampusBuddyKictApp());

    expect(find.text('Campus Buddy KICT'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Courses'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
  });

  testWidgets('Courses screen shows the timetable and summary card',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: CoursesScreen()));

    expect(find.text('My Courses'), findsOneWidget);
    expect(find.text('CSCI 4311'), findsOneWidget);
    expect(find.textContaining('6 courses'), findsOneWidget);
    expect(find.textContaining('credit hours'), findsOneWidget);
  });

  testWidgets('Courses screen can switch between list and grid',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: CoursesScreen()));

    expect(find.byIcon(Icons.grid_on), findsNothing);
    await tester.tap(find.byIcon(Icons.list));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.grid_on), findsOneWidget);
  });

  testWidgets('Star toggles a course favourite', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: CoursesScreen()));

    expect(find.byIcon(Icons.star), findsNothing);
    await tester.tap(find.byIcon(Icons.star_border).first);
    await tester.pump();

    expect(find.byIcon(Icons.star), findsOneWidget);
  });

  testWidgets('Add dialog validates then adds a course',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: CoursesScreen()));

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('Add a course'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'hello');
    await tester.enterText(find.byType(TextFormField).at(1), 'Test Course');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(find.text('Format: 4 letters + 4 digits'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'TEST 1010');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    expect(find.textContaining('7 courses'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('TEST 1010'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('TEST 1010'), findsOneWidget);
  });

  testWidgets('Detail page removes the tapped course',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: CoursesScreen()));

    await tester.tap(find.text('CSCI 4311'));
    await tester.pumpAndSettle();
    expect(find.text('Remove this course'), findsOneWidget);

    await tester.tap(find.text('Remove this course'));
    await tester.pumpAndSettle();

    expect(find.text('CSCI 4311'), findsNothing);
    expect(find.textContaining('5 courses'), findsOneWidget);
  });

  testWidgets('Swipe removes a course and UNDO restores it',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: CoursesScreen()));

    await tester.drag(find.text('CSCI 1301'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('CSCI 1301'), findsNothing);
    expect(find.text('UNDO'), findsOneWidget);

    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(find.text('CSCI 1301'), findsOneWidget);
  });

  test('PrayerTimes.fromJson strips the timezone and keeps the date', () {
    final times = PrayerTimes.fromJson(
      const {
        'Fajr': '05:50 (MYT)',
        'Sunrise': '07:05 (MYT)',
        'Dhuhr': '13:10 (MYT)',
        'Asr': '16:30 (MYT)',
        'Maghrib': '19:05 (MYT)',
        'Isha': '20:20 (MYT)',
        'Imsak': '05:40 (MYT)',
        'Sunset': '19:05 (MYT)',
      },
      '07-12-2026',
    );

    expect(times.fajr, '05:50');
    expect(times.imsak, '05:40');
    expect(times.sunset, '19:05');
    expect(times.gregorianDate, '07-12-2026');
  });

  test('PrayerTimes.fromJson survives missing keys', () {
    final times = PrayerTimes.fromJson(const {}, '01-01-2026');

    expect(times.fajr, '—');
    expect(times.isha, '—');
  });
}
