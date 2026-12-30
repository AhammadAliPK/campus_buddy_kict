import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // Week 12 Step 4
import 'package:firebase_auth/firebase_auth.dart'; // Week 12 Step 6
import 'firebase_options.dart'; // Week 12 Step 4
import 'package:campus_buddy_kict/shell_screen.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart';
import 'package:campus_buddy_kict/screens/sign_in_screen.dart'; // Week 12 Step 6

// Week 12 Step 4: Firebase must be ready before the first widget
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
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
      // Week 12 Step 5: the AuthGate. The stream decides what home is.
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          return snapshot.hasData
              ? const ShellScreen()
              : const SignInScreen();
        },
      ),
      // Step 6 (Week 6): pages you can open by name, like an address
      routes: {
        '/about': (context) => const AboutScreen(),
      },
    );
  }
}
