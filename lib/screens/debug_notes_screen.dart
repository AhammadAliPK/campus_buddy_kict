import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class DebugNotesScreen extends StatefulWidget {
  const DebugNotesScreen({super.key});

  @override
  State<DebugNotesScreen> createState() => _DebugNotesScreenState();
}

class _DebugNotesScreenState extends State<DebugNotesScreen> {
  late final _rows = NotesDb.instance.debugNotes();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SELECT * FROM notes')),
      body: FutureBuilder(
        future: _rows,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rows = snapshot.data!;
          final pretty = const JsonEncoder.withIndent('  ').convert(rows);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              '${rows.length} rows\n\n$pretty',
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          );
        },
      ),
    );
  }
}
