import 'package:campus_buddy_kict/about_screen.dart';
import 'package:campus_buddy_kict/auth_gate.dart';
import 'package:campus_buddy_kict/firebase_options.dart';
import 'package:campus_buddy_kict/screens/debug_db_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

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
      initialRoute: '/',
      routes: {
        '/': (context) => const AuthGate(),
        '/about': (context) => const AboutScreen(),
        '/debug': (context) => const DebugDbScreen(),
      },
    );
  }
}
