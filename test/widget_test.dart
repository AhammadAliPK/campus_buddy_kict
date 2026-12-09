
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_buddy_kict/main.dart';

void main() {
  testWidgets('Campus Buddy displays Monday courses',
          (WidgetTester tester) async {
        await tester.pumpWidget(const CampusBuddyKictApp());

        expect(find.text('My Courses'), findsOneWidget);

        expect(
          find.textContaining('7 courses · 18.5 credit hours'),
          findsOneWidget,
        );

        expect(find.text('CCUB 1062'), findsOneWidget);
        expect(find.text('CSCI 4321'), findsOneWidget);
        expect(find.text('UNGS 2290'), findsOneWidget);

        // Non-Monday courses should be filtered out.
        expect(find.text('CSCI 4311'), findsNothing);
      });
}
