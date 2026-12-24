import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class DebugDbScreen extends StatelessWidget {
  const DebugDbScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Debug: notes table')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: NotesDb.instance.rawNotes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }
          final rows = snapshot.data ?? [];
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              const JsonEncoder.withIndent('  ').convert(rows),
            ),
          );
        },
      ),
    );
  }
}
