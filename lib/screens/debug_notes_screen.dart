import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

/// Week 11 homework 3 (optional): the notes table exactly as SQLite holds it,
/// from rawQuery('SELECT * FROM notes'). Opened from the bug icon on the
/// Notes screen, which only appears in debug builds.
class DebugNotesScreen extends StatelessWidget {
  const DebugNotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SELECT * FROM notes')),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: NotesDb.instance.rawNotes(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Query failed: ${snap.error}'));
          }
          final rows = snap.data;
          if (rows == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (rows.isEmpty) return const Center(child: Text('0 rows'));
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: rows.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, i) => SelectableText(
              rows[i].entries.map((e) => '${e.key}: ${e.value}').join('\n'),
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          );
        },
      ),
    );
  }
}
