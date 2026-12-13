import 'package:flutter_test/flutter_test.dart';
import 'package:campus_buddy_kict/main.dart';

void main() {
  testWidgets('Campus Buddy boots cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const CampusBuddyApp());
    expect(find.text('Campus Buddy KICT'), findsOneWidget);
  });
}