import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/home_screen.dart';
import 'package:campus_buddy_kict/screens/courses_screen.dart';
import 'package:campus_buddy_kict/screens/profile_screen.dart';
import 'package:campus_buddy_kict/screens/placeholder_screen.dart'; // ← add at top
import 'package:campus_buddy_kict/services/reminder_service.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});
  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _tab = 0;

  // Week 10 — set up notifications once, here in the shell (no async main).
  @override
  void initState() {
    super.initState();
    ReminderService.init();
    ReminderService.tapped.addListener(_openTappedTab);
  }

  @override
  void dispose() {
    ReminderService.tapped.removeListener(_openTappedTab);
    super.dispose();
  }

  // Tapping a class reminder opens the Courses tab (payload 'courses').
  void _openTappedTab() {
    final payload = ReminderService.tapped.value;
    if (payload == 'courses') setState(() => _tab = 1);
    if (payload == 'home') setState(() => _tab = 0);
    // clear it, so tapping the same kind of reminder again still works
    if (payload != null) ReminderService.tapped.value = null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          HomeScreen(),
          CoursesScreen(),
          ProfileScreen(),
          PlaceholderScreen(title: 'Notes', arrivesWeek: 11), // ← NEW (4th)
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_outlined),
            selectedIcon: Icon(Icons.list),
            label: 'Courses',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.note_outlined), // ← NEW (4th)
            selectedIcon: Icon(Icons.note),
            label: 'Notes',
          ),
        ],
      ),
    );
  }
}
