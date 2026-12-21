import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

// Homework 3 (optional): a hidden screen that shows the raw database rows.
// Open it by long-pressing the "Campus Buddy KICT" title on Home.
class DebugDbScreen extends StatelessWidget {
  const DebugDbScreen({super.key});

  Future<String> _dump() async {
    const pretty = JsonEncoder.withIndent('  ');
    final out = StringBuffer();
    for (final table in ['notes', 'courses', 'profile']) {
      final rows = await NotesDb.instance.rawRows(table);
      out.writeln('== $table (${rows.length} rows) ==');
      out.writeln(pretty.convert(rows));
      out.writeln();
    }
    return out.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Debug: database')),
      body: FutureBuilder<String>(
        future: _dump(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: SelectableText(snapshot.data!,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          );
        },
      ),
    );
  }
}
