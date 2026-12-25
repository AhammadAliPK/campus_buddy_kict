import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/screens/note_editor_screen.dart';

// Week 11: the Notes tab, backed by SQLite.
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

  // Step 9 (+ Step 23: keeps the search filter when reloading)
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

  // Step 23: every keystroke searches the database
  Future<void> _search(String q) async {
    _query = q.trim();
    final notes = _query.isEmpty
        ? await NotesDb.instance.listAll()
        : await NotesDb.instance.search(_query);
    if (!mounted) return;
    setState(() => _notes = notes);
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (!_searching) _search(''); // closing search shows everything again
  }

  // Step 12 + 19: open the editor; reload only when it says "I saved"
  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: existing)),
    );
    if (saved == true) _reload(); // only when something changed
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Step 23: while searching, the title IS the search box
        title: _searching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search notes',
                  border: InputBorder.none,
                ),
                onChanged: _search,
              )
            : const Text('My notes'),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            tooltip: 'Search',
            onPressed: _toggleSearch,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notes.isEmpty
              ? Center(
                  child: Text(_query.isEmpty ? 'No notes yet' : 'No matches'))
              // Step 21: pull to refresh
              : RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.builder(
                    itemCount: _notes.length,
                    // Step 11 + 20: one row = one Note, swipe to delete
                    itemBuilder: (context, i) {
                      final note = _notes[i];
                      return Dismissible(
                        key: ValueKey(note.id), // identity, never the position
                        onDismissed: (_) async {
                          setState(() => _notes.removeAt(i)); // gone at once
                          await NotesDb.instance.delete(note.id!);
                          await _reload();
                        },
                        background: Container(color: Colors.red),
                        child: ListTile(
                          title: Text(note.title,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${note.body}\n${note.updatedAt}',
                              maxLines: 2, overflow: TextOverflow.ellipsis),
                          isThreeLine: true,
                          onTap: () => _openEditor(note), // Step 18
                        ),
                      );
                    },
                  ),
                ),
      // Step 12: the + button
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
