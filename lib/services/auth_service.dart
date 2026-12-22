import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';

/// Thrown by the local demo fallback with the same machine codes
/// Firebase uses (`user-not-found`, `email-already-in-use`, ...),
/// so SignInScreen can show the same human messages (lab Step 10).
class LocalAuthException implements Exception {
  const LocalAuthException(this.code);
  final String code;
}

/// Week 12 — one thin wrapper over the lab's four auth verbs.
///
/// Real mode (teacher's firebase_options.dart pasted in, values no
/// longer `FILL_ME_IN`): every call below is exactly the lab's
/// `FirebaseAuth.instance.*` call — createUserWithEmailAndPassword,
/// signInWithEmailAndPassword, signOut, currentUser.
///
/// Local fallback (placeholder config, or a platform Firebase does
/// not support such as Linux desktop): keeps ONE demo account +
/// session in SharedPreferences, so the AuthGate flow (sign up ->
/// app flips to shell -> sign out -> back to sign-in) can still be
/// run and screenshotted before the teacher-led Step 2 setup.
/// This fallback never runs once a real config is in place.
class AuthService {
  AuthService._();

  /// True only after main() successfully initialised Firebase with
  /// a real (non-placeholder) firebase_options.dart.
  static bool isFirebaseReady = false;

  /// Local-fallback session: signed-in email, or null when signed out.
  /// The AuthGate listens to this in fallback mode the same way it
  /// listens to `authStateChanges()` in real mode.
  static final ValueNotifier<String?> localUserEmail = ValueNotifier<String?>(
    null,
  );

  static const _kEmail = 'week12_local_email';
  static const _kPassword = 'week12_local_password'; // demo fallback only!
  static const _kSession = 'week12_local_session';

  /// True while lib/firebase_options.dart still has FILL_ME_IN values.
  static bool get optionsArePlaceholder {
    try {
      final o = DefaultFirebaseOptions.android;
      return o.projectId == 'FILL_ME_IN' || o.apiKey == 'FILL_ME_IN';
    } catch (_) {
      return true;
    }
  }

  /// Lab Step 15 equivalent: FirebaseAuth.instance.currentUser?.email
  /// in real mode; the local session email in fallback mode.
  static String? get currentEmail => isFirebaseReady
      ? FirebaseAuth.instance.currentUser?.email
      : localUserEmail.value;

  /// Lab Steps 9: sign up also signs in (the AuthGate stream flips).
  static Future<void> signUp({
    required String email,
    required String password,
  }) async {
    if (isFirebaseReady) {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_kEmail) == email) {
      throw const LocalAuthException('email-already-in-use');
    }
    if (password.length < 6) {
      throw const LocalAuthException('weak-password');
    }
    await prefs.setString(_kEmail, email);
    await prefs.setString(_kPassword, password);
    await prefs.setString(_kSession, email);
    localUserEmail.value = email;
  }

  /// Lab Step 9: sign in.
  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    if (isFirebaseReady) {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_kEmail) != email) {
      throw const LocalAuthException('user-not-found');
    }
    if (prefs.getString(_kPassword) != password) {
      throw const LocalAuthException('invalid-credential');
    }
    await prefs.setString(_kSession, email);
    localUserEmail.value = email;
  }

  /// Lab Step 14: `FirebaseAuth.instance.signOut()` in real mode.
  /// No navigation either way — the AuthGate stream/notifier flips.
  static Future<void> signOut() async {
    if (isFirebaseReady) {
      await FirebaseAuth.instance.signOut();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSession);
    localUserEmail.value = null;
  }

  /// Restore a remembered local session (checkpoint 3: restart ->
  /// still signed in). Real Firebase sessions persist by themselves.
  static Future<void> loadLocalSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      localUserEmail.value = prefs.getString(_kSession);
    } catch (_) {
      localUserEmail.value = null;
    }
  }

  /// Widget-test hook: pretend a local session exists without
  /// touching SharedPreferences / Firebase.
  static void debugSignInLocally(String email) => localUserEmail.value = email;
  static void debugSignOutLocally() => localUserEmail.value = null;
}
