import 'dart:async';

import 'package:campus_buddy_kict/main.dart';
import 'package:campus_buddy_kict/shell_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

// Simulate Firebase without creating real accounts.
class _TestUser extends Fake implements User {}

class _TestAuth extends Fake implements FirebaseAuth {
  final sessions = StreamController<User?>();

  late final request = Completer<UserCredential>();

  int registrations = 0;
  int logins = 0;

  String? submittedEmail;

  @override
  Stream<User?> authStateChanges() => sessions.stream;

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    registrations++;

    submittedEmail = email;

    return request.future;
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    logins++;

    submittedEmail = email;

    return request.future;
  }
}

void main() {
  late _TestAuth auth;

  final fields = find.byType(TextFormField);

  setUp(() {
    auth = _TestAuth();

    addTearDown(auth.sessions.close);
  });

  Future<void> openForm(WidgetTester tester) async {
    await tester.pumpWidget(CampusBuddyKictApp(auth: auth));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    auth.sessions.add(null);

    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);

    expect(find.byType(ShellScreen), findsNothing);
  }

  Future<void> openRegistration(WidgetTester tester) async {
    await openForm(tester);

    await tester.tap(find.byType(TextButton));

    await tester.pumpAndSettle();

    expect(fields, findsNWidgets(3));

    await tester.enterText(fields.at(0), '  student@example.com  ');

    await tester.enterText(fields.at(1), 'account123');
  }

  testWidgets('Invalid credentials stop before Firebase', (tester) async {
    await openForm(tester);

    expect(fields, findsNWidgets(2));

    await tester.enterText(fields.first, 'student');

    await tester.enterText(fields.last, '123');

    await tester.tap(find.text('Sign in'));

    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email'), findsOneWidget);

    expect(find.text('Use at least 6 characters'), findsOneWidget);

    expect(auth.logins, 0);
  });

  testWidgets('Only registration requires matching passwords', (tester) async {
    await openRegistration(tester);

    await tester.enterText(fields.last, 'somethingElse');

    await tester.tap(find.text('Sign up'));

    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match'), findsOneWidget);

    expect(auth.registrations, 0);

    await tester.tap(find.byType(TextButton));

    await tester.pumpAndSettle();

    expect(fields, findsNWidgets(2));

    expect(find.text('Passwords do not match'), findsNothing);
  });

  testWidgets('Registration locks both actions and recovers on error', (
    tester,
  ) async {
    await openRegistration(tester);

    await tester.enterText(fields.last, 'account123');

    await tester.tap(find.text('Sign up'));

    await tester.pump();

    expect(auth.registrations, 1);

    expect(auth.submittedEmail, 'student@example.com');

    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    expect(
      tester.widget<TextButton>(find.byType(TextButton)).onPressed,
      isNull,
    );

    auth.request.completeError(
      FirebaseAuthException(code: 'email-already-in-use'),
    );

    await tester.pumpAndSettle();

    expect(find.textContaining('already has an account'), findsOneWidget);

    expect(
      tester.widget<TextButton>(find.byType(TextButton)).onPressed,
      isNotNull,
    );

    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
  });

  testWidgets('Sign-in errors keep the email and explain what went wrong', (
    tester,
  ) async {
    await openForm(tester);

    await tester.enterText(fields.first, 'student@example.com');

    await tester.enterText(fields.last, 'test1234');

    await tester.tap(find.text('Sign in'));

    await tester.pump();

    expect(auth.logins, 1);
    expect(auth.registrations, 0);

    auth.request.completeError(
      FirebaseAuthException(code: 'invalid-credential'),
    );

    await tester.pumpAndSettle();

    expect(find.text('Email or password is incorrect.'), findsOneWidget);

    expect(find.text('student@example.com'), findsOneWidget);
  });

  testWidgets('Auth changes show Home, allow Courses and return to sign-in', (
    tester,
  ) async {
    await openForm(tester);

    // Simulate local storage during navigation.
    final originalFactory = databaseFactoryOrNull;

    SqflitePlugin.registerWith();

    addTearDown(() => databaseFactoryOrNull = originalFactory);

    final pendingPath = Completer<String>();

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.tekartik.sqflite'),
      (call) => pendingPath.future,
    );

    auth.sessions.add(_TestUser());

    await tester.pump();

    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(ShellScreen), findsOneWidget);

    expect(find.text('Campus Buddy KICT'), findsOneWidget);

    expect(find.text('Prayer times'), findsOneWidget);

    expect(find.text('Campus links'), findsOneWidget);

    await tester.tap(find.text('Courses'));

    await tester.pump();

    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('My Courses'), findsOneWidget);

    auth.sessions.add(null);

    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);

    expect(find.byType(ShellScreen), findsNothing);
  });
}
