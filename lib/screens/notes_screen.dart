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

  // Step 23: search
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

  // Step 19: reload only when the editor really saved
  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: existing)),
    );
    if (saved == true) _reload();
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      _query = '';
    });
    _reload(); // closing search shows every note again
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                    hintText: 'Search notes', border: InputBorder.none),
                onChanged: (q) {
                  _query = q.trim();
                  _reload();
                },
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
              ? Center(
                  child: Text(_query.isEmpty
                      ? 'No notes yet'
                      : 'No notes match "$_query"'))
              : RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.builder(
                    itemCount: _notes.length,
                    itemBuilder: (context, i) {
                      final note = _notes[i]; // one row = one Note object
                      return Dismissible(
                        key: ValueKey(note.id), // identity, never the position
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) async {
                          await NotesDb.instance.delete(note.id!);
                          await _reload();
                        },
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        child: ListTile(
                          title: Text(note.title,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${note.body}\n${note.updatedAt}',
                              maxLines: 2, overflow: TextOverflow.ellipsis),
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
