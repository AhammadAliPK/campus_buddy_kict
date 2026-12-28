import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/shell_screen.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart';
import 'package:campus_buddy_kict/screens/debug_notes_screen.dart';
import 'package:campus_buddy_kict/screens/sign_in_screen.dart';

import 'firebase_options.dart';

/// Week 12 — Firebase must be ready before the first widget builds.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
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
      home: const AuthGate(),
      routes: {
        '/about': (context) => const AboutScreen(),
        '/debug-notes': (context) => const DebugNotesScreen(),
      },
    );
  }
}

/// Week 12 — the one place that decides: signed in -> the app, signed out ->
/// the sign-in screen. authStateChanges() announces the user at start-up and
/// again at every sign-in and sign-out, so no screen has to navigate.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // kept in State: a new stream on every build would flash the spinner
  final _authChanges = FirebaseAuth.instance.authStateChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.hasData ? const ShellScreen() : const SignInScreen();
      },
    );
  }
}
