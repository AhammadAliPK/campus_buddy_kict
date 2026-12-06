import 'package:campus_buddy_kict/main.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('pulling down refreshes prayer times', (tester) async {
    var requestCount = 0;

    Future<PrayerTimes> fetchPrayerTimes() async {
      requestCount++;
      return const PrayerTimes(
        fajr: '05:50',
        sunrise: '07:02',
        dhuhr: '13:10',
        asr: '16:20',
        maghrib: '19:15',
        isha: '20:25',
        gregorianDate: '06-12-2026',
      );
    }

    await tester.pumpWidget(
      MaterialApp(home: PrayerScreen(loadPrayerTimes: fetchPrayerTimes)),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await tester.pumpAndSettle();

    expect(requestCount, 2);
  });

  testWidgets('swiping removes courses with confirmation and undo', (
    tester,
  ) async {
    await tester.pumpWidget(const CampusBuddyKictApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const ValueKey('CSCI 4334')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('CSCI 4334'), findsNothing);
    expect(find.text('CSCI 4334 removed'), findsOneWidget);

    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(find.text('CSCI 4334'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('CSCI 4311')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Remove enrolled course?'), findsOneWidget);

    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();
    expect(find.text('CSCI 4311'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('CSCI 4311')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('CSCI 4311'), findsNothing);
  });

  testWidgets('long-press course menu can toggle favourite and remove', (
    tester,
  ) async {
    await tester.pumpWidget(const CampusBuddyKictApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();

    final course = find.byKey(const ValueKey('CSCI 4334'));
    await tester.longPress(course);
    await tester.pumpAndSettle();
    expect(find.text('Toggle favourite'), findsOneWidget);

    await tester.tap(find.text('Toggle favourite'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: course, matching: find.byIcon(Icons.star_border)),
      findsOneWidget,
    );

    await tester.longPress(course);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('CSCI 4334'), findsNothing);
  });

  testWidgets('courses can be reordered using the drag handle', (tester) async {
    await tester.pumpWidget(const CampusBuddyKictApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();

    final courseCode = find.text('CSCI 4334');
    final originalTop = tester.getTopLeft(courseCode).dy;
    final handle = find.byTooltip('Drag to reorder').first;
    await tester.drag(handle, const Offset(0, 300));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(courseCode).dy, greaterThan(originalTop));
  });

  testWidgets('double-tapping the profile avatar cycles its ring color', (
    tester,
  ) async {
    await tester.pumpWidget(const CampusBuddyKictApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    final avatar = find.byKey(const ValueKey('profile-avatar'));
    CircleAvatar ring() => tester.widget<CircleAvatar>(
      find.descendant(of: avatar, matching: find.byType(CircleAvatar)).first,
    );

    expect(ring().backgroundColor, Colors.teal);
    await tester.tap(avatar);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(avatar);
    await tester.pumpAndSettle();
    expect(ring().backgroundColor, Colors.amber);
  });

  testWidgets('offline map opens with pinch-zoom support', (tester) async {
    await tester.pumpWidget(const CampusBuddyKictApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Campus links'));
    await tester.pumpAndSettle();

    expect(find.text('View offline map'), findsOneWidget);
    await tester.tap(find.text('View offline map'));
    await tester.pumpAndSettle();

    expect(find.text('Campus map'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });
}
