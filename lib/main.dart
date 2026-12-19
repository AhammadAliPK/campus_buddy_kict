import 'package:campus_buddy_kict/about_screen.dart';
import 'package:campus_buddy_kict/home_shell.dart';
import 'package:campus_buddy_kict/screens/debug_db_screen.dart';
import 'package:flutter/material.dart';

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
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeShell(),
        '/about': (context) => const AboutScreen(),
        '/debug': (context) => const DebugDbScreen(),
      },
    );
  }
}
