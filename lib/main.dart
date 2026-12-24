import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/about_screen.dart';
import 'screens/sign_in_screen.dart';
import 'shell_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Week 12: initialise Firebase before running the app.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(CampusBuddyKictApp(auth: FirebaseAuth.instance));
}

class CampusBuddyKictApp extends StatelessWidget {
  const CampusBuddyKictApp({super.key, required this.auth});

  final FirebaseAuth auth;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Buddy KICT',

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),

      // Week 12: protect the application using AuthGate.
      home: AuthGate(auth: auth),

      routes: {'/about': (context) => const AboutScreen()},
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.auth});

  final FirebaseAuth auth;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Listen to changes in the authentication session.
  late final Stream<User?> _session = widget.auth.authStateChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _session,

      builder: (context, snapshot) {
        // Wait for Firebase to check the current session.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Handle authentication stream errors.
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text(
                'Could not check your account. '
                'Please restart the app.',
              ),
            ),
          );
        }

        // Signed-in users can access the application.
        // Signed-out users see the authentication form.
        return snapshot.hasData
            ? const ShellScreen()
            : SignInScreen(auth: widget.auth);
      },
    );
  }
}
