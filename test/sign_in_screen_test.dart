import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_buddy_kict/screens/sign_in_screen.dart';

// These only exercise the local checks, which run before any Firebase call.
void main() {
  Future<void> open(WidgetTester tester) =>
      tester.pumpWidget(const MaterialApp(home: SignInScreen()));

  testWidgets('Sign-in mode: bad email and short password are caught locally',
      (tester) async {
    await open(tester);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Confirm password'),
        findsNothing);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'), 'not-an-email');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), '123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();

    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('6+ characters'), findsOneWidget);
  });

  testWidgets('Homework 1: confirm password shows only in sign-up mode '
      'and must match', (tester) async {
    await open(tester);
    await tester.tap(find.text('New here? Create an account'));
    await tester.pump();

    expect(find.text('Create account'), findsOneWidget);
    final confirm = find.widgetWithText(TextFormField, 'Confirm password');
    expect(confirm, findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'), 'a@b.com');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), 'secret1');
    await tester.enterText(confirm, 'secret2');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign up'));
    await tester.pump();
    expect(find.text('Passwords do not match'), findsOneWidget);

    // Back to sign-in: the confirm field goes away again.
    await tester.tap(find.text('Have an account? Sign in'));
    await tester.pump();
    expect(confirm, findsNothing);
    // The email the user typed is kept (Handout 12 §5b).
    expect(find.text('a@b.com'), findsOneWidget);
  });
}
