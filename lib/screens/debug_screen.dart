import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class DebugScreen extends StatelessWidget {
  const DebugScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Database Debug'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: NotesDb.instance.debugNotes(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final rows = snapshot.data!;
          final formatted =
              const JsonEncoder.withIndent('  ').convert(rows);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              formatted,
              style: const TextStyle(
                fontFamily: 'monospace',
              ),
            ),
          );
        },
      ),
    );
  }
}