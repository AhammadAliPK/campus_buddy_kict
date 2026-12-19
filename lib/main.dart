import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/shell_screen.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart';
import 'package:campus_buddy_kict/screens/debug_db_screen.dart';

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
      home: const ShellScreen(),
      routes: {
        '/about': (context) => AboutScreen(),
        // Week 11 homework 3 (optional, hidden): raw notes dump.
        '/debug/db': (context) => const DebugDbScreen(),
      },
    );
  }
}
