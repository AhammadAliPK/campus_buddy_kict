import 'package:flutter/cupertino.dart';
import 'package:campus_buddy_kict/screens/home_screen.dart';
import 'package:campus_buddy_kict/screens/courses_screen.dart';
import 'package:campus_buddy_kict/screens/profile_screen.dart';
import 'package:campus_buddy_kict/screens/notes_screen.dart'; // Week 11
import 'package:campus_buddy_kict/services/reminder_service.dart'; // Week 10

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  // Week 10 — start the notification service once, when the app opens
  @override
  void initState() {
    super.initState();
    ReminderService.init();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoTabScaffold(
      tabBar: CupertinoTabBar(
        items: const [
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.list_bullet),
            label: 'Courses',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.person),
            label: 'Profile',
          ),
          BottomNavigationBarItem(           // Week 11
            icon: Icon(CupertinoIcons.doc_text),
            label: 'Notes',
          ),
        ],
      ),
      tabBuilder: (context, index) {
        switch (index) {
          case 0:
            return const HomeScreen();
          case 1:
            return const CoursesScreen();
          case 2:
            return const ProfileScreen();
          case 3:                             // Week 11
          default:
            return const NotesScreen();
        }
      },
    );
  }
}