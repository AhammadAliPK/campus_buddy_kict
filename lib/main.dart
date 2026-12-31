import 'package:firebase_auth/firebase_auth.dart'; // <- ADD (Week 12 Step 6)
import 'package:firebase_core/firebase_core.dart'; // <- ADD (Week 12 Step 4)
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/firebase_options.dart'; // <- ADD (Week 12 Step 4)
import 'package:campus_buddy_kict/shell_screen.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart';
import 'package:campus_buddy_kict/screens/debug_db_screen.dart'; // ← NEW (W11 HW 3)
import 'package:campus_buddy_kict/screens/sign_in_screen.dart'; // <- ADD (Week 12 Step 6)

// <- CHANGE (Week 12 Step 4): Firebase must be ready before the first widget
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
      // <- CHANGE (Week 12 Step 5): the AuthGate. Nobody calls Navigator to
      // sign in or out — the stream emits a new user (or null) and this
      // builder swaps the whole screen.
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return snapshot.hasData ? const ShellScreen() : const SignInScreen();
        },
      ),
      routes: {
        '/about': (context) => const AboutScreen(),
        '/debug-db': (context) => const DebugDbScreen(), // ← NEW (W11 HW 3)
      },
    );
  }
}
