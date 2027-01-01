import 'dart:async';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/screens/note_editor_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<Note> _notes = [];
  bool _loading = true;
  bool _searching = false;
  String _query = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);

    final notes = _query.isEmpty
        ? await NotesDb.instance.listAll()
        : await NotesDb.instance.search(_query);

    if (!mounted) return;

    setState(() {
      _notes = notes;
      _loading = false;
    });
  }

  void _onSearchChanged(String q) {
    _query = q;
    _debounce?.cancel();

    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => _reload(),
    );
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
    });

    if (!_searching) {
      _debounce?.cancel();
      _query = '';
      _reload();
    }
  }

  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(note: existing),
      ),
    );

    if (saved == true) _reload();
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
                onChanged: _onSearchChanged,
              )
            : const Text('My notes'),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: _toggleSearch,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notes.isEmpty
              ? const Center(child: Text('No notes yet'))
              : RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.builder(
                    itemCount: _notes.length,
                    itemBuilder: (context, i) {
                      final note = _notes[i];

                      return Dismissible(
                        key: ValueKey(note.id),
                        onDismissed: (_) async {
                          await NotesDb.instance.delete(note.id!);
                          if (!mounted) return;
                          await _reload();
                        },
                        background: Container(color: Colors.red),
                        child: ListTile(
                          title: Text(
                            note.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${note.body}\n${note.updatedAt}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: true,
                          onTap: () => _openEditor(note),
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add),
      ),
    );
  }
}