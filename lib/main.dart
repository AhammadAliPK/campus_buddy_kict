import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart';
import 'package:campus_buddy_kict/screens/debug_notes_screen.dart';
import 'package:campus_buddy_kict/screens/sign_in_screen.dart';
import 'package:campus_buddy_kict/services/course_reminders.dart';
import 'package:campus_buddy_kict/shell_screen.dart';

// Week 12 (Step 4): Firebase must be ready before the first widget, so main()
// waits for it before runApp.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // engine not ready yet — wait
  Object? firebaseProblem;
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options.apiKey.contains('FILL_ME_IN')) {
      firebaseProblem = 'lib/firebase_options.dart is still the placeholder.';
    } else {
      await Firebase.initializeApp(options: options);
    }
  } catch (e) {
    firebaseProblem = e;
  }
  runApp(CampusBuddyKictApp(firebaseProblem: firebaseProblem));
  // Week 11 homework 2: bring back class bells after a restart. Not awaited,
  // so the first screen never waits for it.
  CourseReminders.restoreAll();
}

class CampusBuddyKictApp extends StatelessWidget {
  const CampusBuddyKictApp(
      {super.key, this.useAuth = true, this.firebaseProblem});

  /// False only in widget tests: there is no Firebase there, so the tests go
  /// straight to the app as if signed in.
  final bool useAuth;

  /// Set when Firebase could not start: shown instead of the sign-in screen.
  final Object? firebaseProblem;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Buddy KICT',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: !useAuth
          ? const ShellScreen()
          : firebaseProblem != null
              ? _FirebaseNotReady(problem: firebaseProblem!)
              // Week 12 (Step 5): the AuthGate. authStateChanges() announces
              // the user now and at every sign-in / sign-out, and this
              // rebuilds — so no screen ever navigates to or from sign-in.
              : StreamBuilder<User?>(
                  stream: FirebaseAuth.instance.authStateChanges(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Scaffold(
                          body: Center(child: CircularProgressIndicator()));
                    }
                    return snapshot.hasData
                        ? const ShellScreen() // signed in -> the app
                        : const SignInScreen(); // signed out -> auth
                  },
                ),
      routes: {
        '/about': (context) => const AboutScreen(),
        '/debug/notes': (context) => const DebugNotesScreen(),
      },
    );
  }
}

/// Shown when Firebase can't start (usually: firebase_options.dart missing or
/// still the placeholder) — a clear message instead of a crash.
class _FirebaseNotReady extends StatelessWidget {
  const _FirebaseNotReady({required this.problem});

  final Object problem;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus Buddy KICT')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 56),
              const SizedBox(height: 12),
              Text('Firebase is not set up yet',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'Put the firebase_options.dart from class into lib/ and '
                'run the app again.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text('$problem',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
