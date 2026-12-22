import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

// Hidden: long-press the Home title. Dumps the raw notes table.
class DebugScreen extends StatelessWidget {
  const DebugScreen({super.key});

  Future<String> _dump() async {
    final db = await NotesDb.instance.database;
    final rows = await db.rawQuery('SELECT * FROM notes');
    return const JsonEncoder.withIndent('  ').convert(rows);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DB debug: notes')),
      body: FutureBuilder<String>(
        future: _dump(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('${snap.error}'));
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              snap.data!,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          );
        },
      ),
    );
  }
}
