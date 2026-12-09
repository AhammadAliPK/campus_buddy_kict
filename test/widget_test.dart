import 'package:flutter_test/flutter_test.dart';
import 'package:campus_buddy_kict/main.dart';

void main() {
  testWidgets('Campus Buddy navigation shell works', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CampusBuddyKictApp());

    expect(find.text('Campus Buddy KICT'), findsOneWidget);
    expect(find.text('Prayer times'), findsOneWidget);
    expect(find.text('Campus links'), findsOneWidget);

    // Navigate to Courses.
    await tester.tap(find.text('Courses').last);
    await tester.pumpAndSettle();

    expect(find.text('My Courses'), findsOneWidget);
    expect(find.text('CCUB 1062'), findsOneWidget);

    // Navigate to Notes.
    await tester.tap(find.text('Notes').last);
    await tester.pumpAndSettle();

    expect(find.text('My Notes'), findsOneWidget);

    // Navigate back to Home.
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();

    expect(find.text('Campus Buddy KICT'), findsOneWidget);
  });
}
