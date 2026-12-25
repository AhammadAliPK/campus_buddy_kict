import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/home_screen.dart';
import 'package:campus_buddy_kict/screens/courses_screen.dart';
import 'package:campus_buddy_kict/screens/notes_screen.dart';
import 'package:campus_buddy_kict/screens/profile_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; // Week 10 Step 7
import 'package:campus_buddy_kict/services/notes_db.dart'; // Week 11 HW2

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _tab = 0;

  // Week 10 Step 7: start the reminder service once, when the app starts
  @override
  void initState() {
    super.initState();
    _restoreBells(); // Week 11 HW2 (it starts the reminder service first)
  }

  // Week 11 Homework 2: on app start, re-schedule every course whose bell
  // is on (read from the database), 15 minutes before its next class.
  Future<void> _restoreBells() async {
    await ReminderService.init();
    final courses = await NotesDb.instance.loadCourses();
    for (final c in courses.where((c) => c.reminderOn)) {
      await ReminderService.schedule(
        c.code.hashCode, // same id as the bell uses
        c.code,
        '${c.name} starts in 15 minutes',
        nextOccurrence(c.day, c.time).subtract(const Duration(minutes: 15)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // No AppBar here on purpose: each screen brings its own Scaffold + AppBar.
    return Scaffold(
      // IndexedStack keeps all tabs alive and shows one at a time,
      // so a starred course is still starred when you come back.
      body: IndexedStack(
        index: _tab,
        children: const [
          HomeScreen(),
          CoursesScreen(),
          NotesScreen(), // Homework 1: fourth tab
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.list_outlined),
              selectedIcon: Icon(Icons.list),
              label: 'Courses'),
          NavigationDestination(
              icon: Icon(Icons.sticky_note_2_outlined),
              selectedIcon: Icon(Icons.sticky_note_2),
              label: 'Notes'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile'),
        ],
      ),
    );
  }
}
