import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

/// Week 11 homework 3 — shows the notes table exactly as SQLite stores it.
/// Hidden: long-press the version number on the About screen.
class DebugNotesScreen extends StatefulWidget {
  const DebugNotesScreen({super.key});

  @override
  State<DebugNotesScreen> createState() => _DebugNotesScreenState();
}

class _DebugNotesScreenState extends State<DebugNotesScreen> {
  // read once here, not in build(), so a rebuild does not query again
  final _rows = NotesDb.instance.rawNotes();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Debug: notes table')),
      body: FutureBuilder(
        future: _rows,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text('Error: ${snapshot.error}');
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              '${snapshot.data!.length} rows\n'
              '${const JsonEncoder.withIndent('  ').convert(snapshot.data)}',
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          );
        },
      ),
    );
  }
}
