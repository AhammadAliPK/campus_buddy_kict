import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class DebugDbScreen extends StatefulWidget {
  const DebugDbScreen({super.key});

  @override
  State<DebugDbScreen> createState() => _DebugDbScreenState();
}

class _DebugDbScreenState extends State<DebugDbScreen> {
  String _table = NotesDb.tables.first;
  late Future<String> _rows = _load();

  Future<String> _load() async {
    final rows = await NotesDb.instance.rawRows(_table);
    final pretty = const JsonEncoder.withIndent('  ').convert(rows);
    return '${rows.length} rows in $_table\n\n$pretty';
  }

  void _pick(String table) => setState(() {
    _table = table;
    _rows = _load();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Database debug'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _pick(_table),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              spacing: 8,
              children: [
                for (final t in NotesDb.tables)
                  ChoiceChip(
                    label: Text(t),
                    selected: t == _table,
                    onSelected: (_) => _pick(t),
                  ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<String>(
              future: _rows,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(
                    snapshot.data!,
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
