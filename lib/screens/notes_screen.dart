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

  // Load all notes — or only the matching ones while searching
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

  // Step 12 + 19: open the editor; reload only if it really saved
  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: existing)),
    );
    if (saved == true) _reload(); // only when something changed
  }

  // Step 20: swipe to delete
  Future<void> _delete(Note note) async {
    // Take the row off the screen FIRST, so the swiped widget disappears
    // straight away — then delete it from the database.
    setState(() => _notes.remove(note));
    await NotesDb.instance.delete(note.id!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Step 23: the title turns into a search box
        title: _searching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search notes...',
                  border: InputBorder.none,
                ),
                onChanged: (q) {
                  _query = q.trim();
                  _reload();
                },
              )
            : const Text('My notes'),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() => _searching = !_searching);
              if (!_searching && _query.isNotEmpty) {
                _query = ''; // closing search shows everything again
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
                  child: Text(_query.isEmpty
                      ? 'No notes yet'
                      : 'No notes match "$_query"'))
              : RefreshIndicator(
                  // Step 21: pull to refresh
                  onRefresh: _reload,
                  child: ListView.builder(
                    itemCount: _notes.length,
                    itemBuilder: (context, i) {
                      final note = _notes[i]; // one row = one Note object
                      return Dismissible(
                        key: ValueKey(note.id), // identity, never the position
                        onDismissed: (_) => _delete(note),
                        background: Container(color: Colors.red),
                        child: ListTile(
                          title: Text(note.title,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                              '${note.body}\n'
                              '${note.updatedAt.toString().substring(0, 16)}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          isThreeLine: true,
                          onTap: () => _openEditor(note), // Step 18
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