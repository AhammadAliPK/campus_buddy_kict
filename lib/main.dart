import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart';
import 'package:campus_buddy_kict/screens/debug_notes_screen.dart';
import 'package:campus_buddy_kict/services/course_reminders.dart';
import 'package:campus_buddy_kict/shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CampusBuddyKictApp());
  // Week 11 homework 2: bring back class bells after a restart. Not awaited,
  // so the first screen never waits for it.
  CourseReminders.restoreAll();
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
      home: const ShellScreen(),
      routes: {
        '/about': (context) => const AboutScreen(),
        '/debug/notes': (context) => const DebugNotesScreen(),
      },
    );
  }
}
