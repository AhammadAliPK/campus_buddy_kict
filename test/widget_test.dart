import 'dart:async';

import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_buddy_kict/main.dart';

// Week 12: the app now starts at the AuthGate, so the tests need a Firebase.
// This fake one lives in memory: no internet, no real accounts.
class FakeAuth extends FirebaseAuthPlatform {
  final _changes = StreamController<UserPlatform?>.broadcast();
  UserPlatform? _user;
  String? failWith; // error code for the next request
  Completer<void>? hold; // keeps a request waiting, to look at the busy state
  final calls = <String>[];

  void reset() {
    _user = null;
    failWith = null;
    hold = null;
    calls.clear();
  }

  @override
  FirebaseAuthPlatform delegateFor({required FirebaseApp app}) => this;

  @override
  FirebaseAuthPlatform setInitialValues({
    InternalUserDetails? currentUser,
    String? languageCode,
  }) => this;

  @override
  UserPlatform? get currentUser => _user;

  @override
  Stream<UserPlatform?> authStateChanges() async* {
    yield _user;
    yield* _changes.stream;
  }

  Future<UserCredentialPlatform> _enter(String call, String email) async {
    calls.add(call);
    await hold?.future;
    final code = failWith;
    if (code != null) throw FirebaseAuthException(code: code);
    _user = FakeUser(this, email);
    _changes.add(_user);
    return FakeCredential(this, _user);
  }

  @override
  Future<UserCredentialPlatform> signInWithEmailAndPassword(
    String email,
    String password,
  ) => _enter('signIn $email $password', email);

  @override
  Future<UserCredentialPlatform> createUserWithEmailAndPassword(
    String email,
    String password,
  ) => _enter('signUp $email $password', email);

  @override
  Future<void> signOut() async {
    _user = null;
    _changes.add(null);
  }
}

class FakeMultiFactor extends MultiFactorPlatform {
  FakeMultiFactor(super.auth);
}

class FakeUser extends UserPlatform {
  FakeUser(FirebaseAuthPlatform auth, String email)
    : super(
        auth,
        FakeMultiFactor(auth),
        InternalUserDetails(
          userInfo: InternalUserInfo(
            uid: 'uid-1',
            email: email,
            isAnonymous: false,
            isEmailVerified: false,
          ),
          providerData: [],
        ),
      );
}

class FakeCredential extends UserCredentialPlatform {
  FakeCredential(FirebaseAuthPlatform auth, UserPlatform? user)
    : super(auth: auth, user: user);
}

void main() {
  final auth = FakeAuth();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    setupFirebaseCoreMocks();
    FirebaseAuthPlatform.instance = auth;
    await Firebase.initializeApp();
  });
  setUp(auth.reset);

  Future<void> fillIn(WidgetTester tester, String email, String pw) async {
    await tester.enterText(find.byType(TextFormField).at(0), email);
    await tester.enterText(find.byType(TextFormField).at(1), pw);
  }

  testWidgets('sign up -> shell -> sign out -> sign-in screen', (tester) async {
    await tester.pumpWidget(const CampusBuddyKictApp());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsOneWidget);
    await fillIn(tester, ' ali@test.com ', 'secret1');
    await tester.enterText(find.byType(TextFormField).at(2), 'secret1');
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(auth.calls, ['signUp ali@test.com secret1']);
    expect(find.text('Prayer times'), findsOneWidget);

    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    expect(find.text('My Courses'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('ali@test.com'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.logout));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bad input never reaches Firebase', (tester) async {
    await tester.pumpWidget(const CampusBuddyKictApp());
    await tester.pumpAndSettle();
    await fillIn(tester, 'nope', '123');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('6+ characters'), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('confirm password: sign-up only, must match', (tester) async {
    await tester.pumpWidget(const CampusBuddyKictApp());
    await tester.pumpAndSettle();
    expect(find.text('Confirm password'), findsNothing);

    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm password'), findsOneWidget);
    await fillIn(tester, 'ali@test.com', 'secret1');
    await tester.enterText(find.byType(TextFormField).at(2), 'secret2');
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(auth.calls, isEmpty);

    // back in sign-in mode the hidden field must not block anything
    await tester.tap(find.text('Have an account? Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm password'), findsNothing);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(auth.calls, ['signIn ali@test.com secret1']);
  });

  testWidgets('busy button, then a readable error', (tester) async {
    await tester.pumpWidget(const CampusBuddyKictApp());
    await tester.pumpAndSettle();
    await fillIn(tester, 'ali@test.com', 'wrong-one');
    auth.failWith = 'invalid-credential';
    final hold = auth.hold = Completer<void>();
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    // the mode toggle is locked too
    await tester.tap(find.text('New here? Create an account'));
    await tester.pump();
    expect(find.text('Welcome back'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);

    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Email or password is incorrect.'), findsNothing);
  });
}
