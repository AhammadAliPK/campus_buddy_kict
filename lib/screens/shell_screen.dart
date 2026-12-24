import 'package:material_ui/material_ui.dart';
import 'package:campus_buddy_kict/screens/home_screen.dart';
import 'package:campus_buddy_kict/screens/courses_screen.dart';
import 'package:campus_buddy_kict/screens/profile_screen.dart';
import 'package:campus_buddy_kict/screens/notes_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; 
import 'package:campus_buddy_kict/screens/notes_screen.dart'; 

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});
 
  @override
  State<ShellScreen> createState() => _ShellScreenState();
}
 
class _ShellScreenState extends State<ShellScreen> {

  int _tab = 0;
  @override                                                     // <- ADD
  void initState() {                                            // <- ADD
    super.initState();
    ReminderService.init();                                     // <- ADD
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
                   NotesScreen(),
                ],
              ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home), label: 'Home'),
                  NavigationDestination(icon: Icon(Icons.list_outlined),
                      selectedIcon: Icon(Icons.list), label: 'Courses'),
                  NavigationDestination(icon: Icon(Icons.person_outline),
                      selectedIcon: Icon(Icons.person), label: 'Profile'),
                  NavigationDestination(icon: Icon(Icons.note_outlined),
                      selectedIcon: Icon(Icons.note), label: 'Notes'),
                  NavigationDestination(icon: Icon(Icons.sticky_note_2_outlined),
                      selectedIcon: Icon(Icons.sticky_note_2), label: 'Notes'),
                ],
              ),
            );
          }
        }