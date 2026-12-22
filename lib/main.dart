import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // Week 12 Step 4
import 'package:firebase_auth/firebase_auth.dart'; // Week 12 Step 5 (User?)
import 'package:campus_buddy_kict/firebase_options.dart'; // Week 12 Step 4
import 'package:campus_buddy_kict/services/auth_service.dart';
import 'package:campus_buddy_kict/screens/sign_in_screen.dart'; // Step 5/6
import 'package:campus_buddy_kict/shell_screen.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart';
import 'package:campus_buddy_kict/screens/debug_db_screen.dart';

/// Week 12 Lab Step 4: Firebase must be ready before the first
/// widget. With the teacher's real firebase_options.dart this is
/// exactly the lab's init; while the file is still the FILL_ME_IN
/// placeholder (or on Linux desktop, which Firebase does not
/// support), we skip it and AuthService's local demo session
/// drives the same AuthGate flow — see auth_service.dart.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // <- ADD (Step 4)
  // Platform-setup Part 6: `flutter run --dart-define=USE_FIREBASE=true`
  // runs against real Firebase. Our gate is a superset of that flow:
  // real mode whenever a non-placeholder teacher file is present
  // (flag or not — lab Step 4), demo otherwise. The flag=true +
  // placeholder case gets a hint instead of a crash.
  const useFirebaseFlag = String.fromEnvironment('USE_FIREBASE') == 'true';
  if (useFirebaseFlag && AuthService.optionsArePlaceholder) {
    debugPrint(
      'Week 12: USE_FIREBASE=true but lib/firebase_options.dart is '
      'still FILL_ME_IN — demo auth. Paste the teacher file (platform '
      'setup Option 1) or run flutterfire configure (Option 2).',
    );
  }
  if (!AuthService.optionsArePlaceholder) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ); // <- ADD (Step 4)
      AuthService.isFirebaseReady = true;
    } catch (e) {
      debugPrint(
        'Week 12: Firebase init unavailable here ($e) — '
        'local demo auth fallback. (Linux desktop / no config.)',
      );
    }
  }
  if (!AuthService.isFirebaseReady) {
    await AuthService.loadLocalSession();
  }
  runApp(const CampusBuddyKictApp());
}

class CampusBuddyKictApp extends StatelessWidget {
  const CampusBuddyKictApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Buddy KICT',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      // Week 12 Lab Step 5 — the AuthGate: signed in -> the app,
      // signed out -> sign-in. Flipping the stream IS the
      // navigation; no Navigator calls anywhere for auth.
      home: AuthService.isFirebaseReady
          ? StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                return snapshot.hasData
                    ? const ShellScreen()
                    : const SignInScreen();
              },
            )
          : ValueListenableBuilder<String?>(
              // Same gate, driven by the local demo session while
              // firebase_options.dart is still a placeholder.
              valueListenable: AuthService.localUserEmail,
              builder: (context, email, _) =>
                  email == null ? const SignInScreen() : const ShellScreen(),
            ),
      routes: {
        '/about': (context) => AboutScreen(),
        // Week 11 homework 3 (optional, hidden): raw notes dump.
        '/debug/db': (context) => const DebugDbScreen(),
      },
    );
  }
}
