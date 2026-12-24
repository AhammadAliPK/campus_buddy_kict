
import 'package:material_ui/material_ui.dart';
import 'package:campus_buddy_kict/screens/shell_screen.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart';
import 'package:campus_buddy_kict/models/note.dart';          // <- ADD
import 'package:campus_buddy_kict/services/notes_db.dart';

void main() {
  runApp(const CampusBuddyKictApp());

  Future<void>(() async {            // <- ADD — TEMP, remove after
    final db = NotesDb.instance;
    await db.insert(Note(title: 'Test', body: 'DB works',
        updatedAt: DateTime.now()));
    print(await db.listAll());
  });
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
      },
    );
  }
}
