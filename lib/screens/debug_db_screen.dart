// Week 11 homework 3 (optional): hidden debug route '/debug/db'.
// Runs SELECT * FROM notes via rawQuery (NotesDb.debugAllNotes) and
// pretty-prints the rows — seeing your data is half of debugging.
// No button links here; navigate with pushNamed('/debug/db') in code.
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class DebugDbScreen extends StatelessWidget {
  const DebugDbScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Debug: notes table')),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: NotesDb.instance.debugAllNotes(),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('DB error: ${snap.error}'));
          }
          final rows = snap.data ?? [];
          if (rows.isEmpty) return const Center(child: Text('(no rows)'));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    row.entries.map((e) => '${e.key}: ${e.value}').join('\n'),
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
