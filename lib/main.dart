import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart'; // <- NEW
import 'package:campus_buddy_kict/shell_screen.dart'; // <- CHANGED
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

void main() {
  runApp(const CampusBuddyKictApp());
  Future<void>(() async {                       // TEMP, remove after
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
      home: const ShellScreen(), // <- CHANGED
      routes: {                                        // <- NEW
        '/about': (context) => const AboutScreen(),
      },
    );
  }
}
