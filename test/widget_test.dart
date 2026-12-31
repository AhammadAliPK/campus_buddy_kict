import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:campus_buddy_kict/main.dart';
import 'package:campus_buddy_kict/models/news_item.dart'; // Week 13
import 'package:campus_buddy_kict/screens/courses_screen.dart'; // Week 13 bonus
import 'package:campus_buddy_kict/services/auth_service.dart';

const _bioText = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthService.debugSignOutLocally();
  });
  tearDown(() => AuthService.debugSignOutLocally());

  Future<void> pumpSignedOutApp(WidgetTester tester) async {
    AuthService.debugSignOutLocally(); // Week 12 AuthGate: signed out
    await tester.pumpWidget(const CampusBuddyKictApp());
    await tester.pump();
  }

  Future<void> openProfileTab(WidgetTester tester) async {
    // Week 12: the AuthGate only lets signed-in users into the shell.
    AuthService.debugSignInLocally('2317783@iium.edu.my');
    await tester.pumpWidget(const CampusBuddyKictApp());
    await tester.pump();
    // App boots on the Home tab; Profile lives in the bottom NavigationBar.
    await tester.tap(find.text('Profile'));
    await tester.pump();
  }

  testWidgets('Profile screen shows app bar, nickname, bio and matric', (
    WidgetTester tester,
  ) async {
    await openProfileTab(tester);

    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Guest Student'), findsOneWidget);
    expect(find.text('2317783'), findsOneWidget);
    expect(find.text(_bioText), findsOneWidget);
    // Week 12 Step 15: who's signed in.
    expect(find.text('2317783@iium.edu.my'), findsOneWidget);
    // Week 12 Step 14: sign-out button lives next to edit.
    expect(find.byIcon(Icons.logout), findsOneWidget);

    final bio = tester.widget<Text>(find.text(_bioText));
    expect(bio.maxLines, 1);
    expect(bio.overflow, TextOverflow.ellipsis);
  });

  testWidgets('Empty nickname falls back to Guest Student', (
    WidgetTester tester,
  ) async {
    await openProfileTab(tester);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pump();

    await tester.enterText(find.byType(TextField).at(0), '   ');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.text('Guest Student'), findsOneWidget);
  });

  // ---- Week 12: AuthGate + sign-in/sign-up screen ----

  testWidgets('Signed out: AuthGate shows sign-in, toggle reveals '
      'confirm-password (Assignment 9 #1)', (WidgetTester tester) async {
    await pumpSignedOutApp(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Confirm password'), findsNothing);
    // Nothing gets into the app while signed out (Checkpoint 2).
    expect(find.text('Prayer times'), findsNothing);

    await tester.tap(find.text('New here? Create an account'));
    await tester.pump();

    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
    expect(find.text('Have an account? Sign in'), findsOneWidget);
  });

  testWidgets('Sign up (local fallback) flips AuthGate into the shell, '
      'sign-out flips back (Checkpoints 3-4)', (WidgetTester tester) async {
    await pumpSignedOutApp(tester);

    await tester.tap(find.text('New here? Create an account'));
    await tester.pump();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      '2317783@iium.edu.my',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    await tester.tap(find.text('Sign up'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // No navigation code ran — the gate flipped by itself.
    expect(find.text('Prayer times'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pump();
    expect(find.text('2317783@iium.edu.my'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.logout));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Prayer times'), findsNothing);
  });

  testWidgets('Mismatched confirm password is rejected (Homework 1)', (
    WidgetTester tester,
  ) async {
    await pumpSignedOutApp(tester);

    await tester.tap(find.text('New here? Create an account'));
    await tester.pump();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      '2317783@iium.edu.my',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.enterText(find.byType(TextFormField).at(2), 'different123');
    await tester.tap(find.text('Sign up'));
    await tester.pump();

    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(find.text('Prayer times'), findsNothing);
  });

  // ---- Week 13: NewsItem decoding (lab Step 6) ----

  test('NewsItem.fromJson accepts int and string ids (json-server versions)', () {
    const base = {
      'title': 'Career Fair @ KICT',
      'body': 'Bring your CV',
      'author': 'KICT Admin',
      'createdAt': '2026-10-12T09:00:00Z',
    };
    expect(NewsItem.fromJson({'id': 1, ...base}).id, 1);
    expect(NewsItem.fromJson({'id': '1', ...base}).id, 1);
  });

  test('NewsItem.fromJson fallbacks: missing body/author/date never crash', () {
    final item = NewsItem.fromJson({'id': 7, 'title': 'T'});
    expect(item.body, '');
    expect(item.author, 'Admin');
    expect(item.id, 7);
  });

  // ---- Week 13 bonus (Steps 19-22): day filter on My Courses ----
  // The filter predates Week 13 in this codebase (ChoiceChip row +
  // _selectedDay + _visibleCourses); this pins the lab's CHECKs.

  testWidgets('Day chips filter the list, summary still counts all, '
      'empty day shows the guard text', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CoursesScreen()),
    );
    await tester.pump();

    // All days: the 3 sample courses are listed.
    expect(find.text('CSCI 4311'), findsOneWidget);
    expect(find.text('CSCI 4321'), findsOneWidget);
    expect(find.text('CSCI 4331'), findsOneWidget);

    // Tuesday only.
    await tester.tap(find.text('Tuesday'));
    await tester.pump();
    expect(find.text('CSCI 4321'), findsOneWidget);
    expect(find.text('CSCI 4311'), findsNothing);
    expect(find.text('CSCI 4331'), findsNothing);
    // Summary card still counts everything.
    expect(find.textContaining('3 courses'), findsOneWidget);

    // Friday has no sample course -> Step 22 empty guard.
    await tester.tap(find.text('Friday'));
    await tester.pump();
    expect(find.text('Nothing here — try another day'), findsOneWidget);
    expect(find.textContaining('3 courses'), findsOneWidget);
  });
}
