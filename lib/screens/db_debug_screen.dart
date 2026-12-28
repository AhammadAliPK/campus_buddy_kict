import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class DbDebugScreen extends StatelessWidget {
  const DbDebugScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DB Debug — notes')),
      body: FutureBuilder<List<DbRow>>(
        future: NotesDb.instance.rawNotes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final pretty = const JsonEncoder.withIndent(
            '  ',
          ).convert(snapshot.data ?? []);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              pretty,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          );
        },
      ),
    );
  }
}