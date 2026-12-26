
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

  // Step 23: Search state
  bool _searching = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _reload();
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

  // Step 23: Search notes
  Future<void> _search(String q) async {
    _query = q;

    final notes = await NotesDb.instance.search(q);

    if (!mounted || _query != q) return;

    setState(() {
      _notes = notes;
      _loading = false;
    });
  }

  // Step 19: Reload only when saved
  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(note: existing),
      ),
    );

    if (saved == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Step 23: Search AppBar
      appBar: AppBar(
        title: _searching
            ? TextField(
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search notes...',
            border: InputBorder.none,
          ),
          onChanged: _search,
        )
            : const Text('My notes'),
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
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notes.isEmpty
          ? Center(
        child: Text(
          _searching
              ? 'No matching notes'
              : 'No notes yet',
        ),
      )
          : RefreshIndicator(
        onRefresh: _reload,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: _notes.length,
          itemBuilder: (context, i) {
            final note = _notes[i];

            return Dismissible(
              key: ValueKey(note.id),
              onDismissed: (_) async {
                setState(() {
                  _notes.removeWhere((n) => n.id == note.id);
                });

                await NotesDb.instance.delete(note.id!);

                if (mounted) await _reload();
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
