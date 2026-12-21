import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class DebugNotesScreen extends StatefulWidget {
  const DebugNotesScreen({super.key});

  @override
  State<DebugNotesScreen> createState() => _DebugNotesScreenState();
}

class _DebugNotesScreenState extends State<DebugNotesScreen> {
  String _output = 'Loading...';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await NotesDb.instance.rawNotes();
    final pretty = const JsonEncoder.withIndent('  ').convert(rows);
    if (!mounted) return;
    setState(() => _output = rows.isEmpty ? '[] (empty table)' : pretty);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug: notes table'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SelectableText(
          _output,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
        ),
      ),
    );
  }
}