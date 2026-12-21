import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/note.dart';
import '../services/notes_db.dart';
import 'note_editor_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _db = NotesDb.instance;

  List<Note> _notes = [];

  String _query = '';

  bool _searching = false;
  bool _loading = true;
  bool _failed = false;

  int _request = 0;

  @override
  void initState() {
    super.initState();

    _reload();
  }

  // Load all notes or search for matching notes.
  Future<void> _reload() async {
    final request = ++_request;

    setState(() => _loading = true);

    try {
      final result = _query.isEmpty
          ? await _db.listAll()
          : await _db.search(_query);

      if (!mounted || request != _request) return;

      setState(() {
        _notes = result;
        _failed = false;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;

      setState(() {
        _loading = false;
        _failed = true;
      });

      debugPrint('Notes: $e');
    }
  }

  // Open the editor for a new or existing note.
  Future<void> _openEditor([Note? note]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          note: note,
        ),
      ),
    );

    // Reload only when the user saves.
    if (mounted && saved == true) {
      await _reload();
    }
  }

  // Swipe left to delete a note.
  Future<void> _remove(Note note) async {
    ++_request;

    setState(() {
      _notes.removeWhere(
        (n) => n.id == note.id,
      );
    });

    try {
      await _db.delete(note.id!);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not delete this note.'),
        ),
      );
    }

    if (mounted) {
      await _reload();
    }
  }

  // Optional assignment: hidden SQLite debugging route.
  Future<void> _debug() async {
    final rows = await _db.debugRows();

    if (!mounted) return;

    final text = const JsonEncoder.withIndent('  ').convert(
      rows,
    );

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: const Text('SQLite rows'),
          ),

          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(text),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_failed) {
      return Center(
        child: FilledButton(
          onPressed: _reload,
          child: const Text('Cannot load notes. Retry'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _reload,

      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),

        padding: const EdgeInsets.only(bottom: 90),

        itemCount: _notes.isEmpty ? 1 : _notes.length,

        itemBuilder: (context, i) {
          if (_notes.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(32),

              child: Center(
                child: Text(
                  _query.isEmpty
                      ? 'No notes yet'
                      : 'No matching notes',
                ),
              ),
            );
          }

          final n = _notes[i];

          final date = n.updatedAt
              .toLocal()
              .toString()
              .substring(0, 16);

          return Dismissible(
            key: ValueKey(n.id),

            direction: DismissDirection.endToStart,

            background: Container(
              color: Colors.red,

              alignment: Alignment.centerRight,

              padding: const EdgeInsets.only(right: 24),

              child: const Icon(
                Icons.delete,
                color: Colors.white,
              ),
            ),

            onDismissed: (_) => _remove(n),

            child: ListTile(
              leading: Icon(
                n.pinned ? Icons.push_pin : Icons.notes,
              ),

              title: Text(
                n.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),

              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    n.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  Text(
                    date,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall,
                  ),
                ],
              ),

              isThreeLine: true,

              onTap: () => _openEditor(n),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                autofocus: true,

                decoration: const InputDecoration(
                  hintText: 'Search notes',
                ),

                onChanged: (v) {
                  _query = v.trim();
                  _reload();
                },
              )
            : GestureDetector(
                onLongPress: kDebugMode && !_failed
                    ? _debug
                    : null,

                child: const Text('My notes'),
              ),

        actions: [
          IconButton(
            icon: Icon(
              _searching ? Icons.close : Icons.search,
            ),

            onPressed: () {
              setState(() {
                _searching = !_searching;
              });

              if (!_searching) {
                _query = '';
                _reload();
              }
            },
          ),
        ],
      ),

      body: _body(),

      floatingActionButton: FloatingActionButton(
        heroTag: 'addNote',

        onPressed: () => _openEditor(),

        child: const Icon(Icons.add),
      ),
    );
  }
}