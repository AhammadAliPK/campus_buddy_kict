import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:campus_buddy_kict/firebase_options.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart';
import 'package:campus_buddy_kict/screens/debug_db_screen.dart';
import 'package:campus_buddy_kict/screens/shell_screen.dart';
import 'package:campus_buddy_kict/screens/sign_in_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final options = DefaultFirebaseOptions.currentPlatform;
  final configured =
      options.apiKey.isNotEmpty && options.apiKey != 'FILL_ME_IN';
  var firebaseReady = false;
  if (configured) {
    try {
      await Firebase.initializeApp(options: options);
      firebaseReady = true;
    } catch (e) {
      debugPrint('Firebase.initializeApp failed: $e');
    }
  }
  runApp(CampusBuddyKictApp(firebaseReady: firebaseReady));
}

class CampusBuddyKictApp extends StatelessWidget {
  const CampusBuddyKictApp({super.key, this.firebaseReady = false});

  final bool firebaseReady;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Buddy KICT',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: firebaseReady ? const _AuthGate() : const ShellScreen(),
      routes: {
        '/about': (context) => const AboutScreen(),
        '/debug-db': (context) => const DebugDbScreen(),
      },
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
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
