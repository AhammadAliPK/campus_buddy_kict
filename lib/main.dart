import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/shell_screen.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart';
import 'package:campus_buddy_kict/screens/debug_db_screen.dart'; // ← NEW (W11 HW 3)

void main() => runApp(const CampusBuddyKictApp());

class CampusBuddyKictApp extends StatelessWidget {
  const CampusBuddyKictApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Buddy KICT',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const ShellScreen(), // ← CHANGED
      routes: {
        '/about': (context) => const AboutScreen(),
        '/debug-db': (context) => const DebugDbScreen(), // ← NEW (W11 HW 3)
      },
    );
  }
}
