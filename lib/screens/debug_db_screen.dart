// ← NEW (Week 11 homework 3, optional): see what is REALLY in the database.
// Hidden: long-press the "My notes" title (debug builds only).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class DebugDbScreen extends StatefulWidget {
  const DebugDbScreen({super.key});

  @override
  State<DebugDbScreen> createState() => _DebugDbScreenState();
}

class _DebugDbScreenState extends State<DebugDbScreen> {
  String _table = 'notes';
  late Future<List<Map<String, Object?>>> _rows = _query();

  // rawQuery('SELECT * FROM notes') — or courses / profile
  Future<List<Map<String, Object?>>> _query() =>
      NotesDb.instance.dumpTable(_table);

  void _pick(String table) => setState(() {
    _table = table;
    _rows = _query();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Database (debug)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _pick(_table),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              spacing: 8,
              children: [
                for (final t in NotesDb.tables)
                  ChoiceChip(
                    label: Text(t),
                    selected: _table == t,
                    onSelected: (_) => _pick(t),
                  ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder(
              future: _rows,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('${snapshot.error}'));
                }
                final rows = snapshot.data!;
                // pretty-print: indented JSON, one row per block
                final text = const JsonEncoder.withIndent('  ').convert(rows);
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(
                    'SELECT * FROM $_table  →  ${rows.length} row(s)\n\n$text',
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
