import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class DebugScreen extends StatefulWidget {
  const DebugScreen({super.key});

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  String _output = 'Loading...';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = await NotesDb.instance.database;
    final rows = await db.rawQuery('SELECT * FROM notes');
    setState(() => _output = const JsonEncoder.withIndent('  ').convert(rows));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Debug: notes')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SelectableText(_output,
            style: const TextStyle(fontFamily: 'monospace')),
      ),
    );
  }
}
