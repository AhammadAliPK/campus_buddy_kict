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
  // Step 9 — the Week 8 loading shape: a flag, a list, one refresh method
  List<Note> _notes = [];
  bool _loading = true;

  // Step 23 — search
  bool _searching = false;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Reads from SQLite: all notes, or only matches while searching.
  Future<void> _reload() async {
    final q = _searchCtrl.text.trim();
    final notes = q.isEmpty
        ? await NotesDb.instance.listAll()
        : await NotesDb.instance.search(q);
    if (!mounted) return;
    setState(() {
      _notes = notes;
      _loading = false;
    });
  }

  /// Steps 12 + 19 — open the editor; reload only if it saved
  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: existing)),
    );
    if (saved == true) _reload(); // only when something changed
  }

  /// Step 23 — search icon on/off
  void _toggleSearch() {
    setState(() {
      if (_searching) _searchCtrl.clear();
      _searching = !_searching;
    });
    _reload();
  }

  String _shortDate(DateTime d) => d.toString().substring(0, 16); // yyyy-MM-dd HH:mm

  // Step 10 — spinner while loading, empty state, then the list
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search notes...',
                  border: InputBorder.none,
                ),
                onChanged: (_) => _reload(), // search on every change
              )
            : const Text('My notes'),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            tooltip: _searching ? 'Close search' : 'Search',
            onPressed: _toggleSearch,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notes.isEmpty
              ? Center(
                  child: Text(_searching ? 'No matching notes' : 'No notes yet'))
              // Step 21 — pull to refresh
              : RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.builder(
                    itemCount: _notes.length,
                    itemBuilder: (context, i) {
                      final note = _notes[i];
                      // Step 20 — swipe left to delete
                      return Dismissible(
                        key: ValueKey(note.id), // identity, never the position
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) async {
                          // remove from the screen FIRST (Flutter requires it),
                          // then from the database
                          setState(() => _notes.removeAt(i));
                          await NotesDb.instance.delete(note.id!);
                        },
                        // Step 11 — one row = one Note
                        child: ListTile(
                          title: Text(note.title,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                              '${note.body}\n${_shortDate(note.updatedAt)}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          isThreeLine: true,
                          onTap: () => _openEditor(note), // Step 18 — edit
                        ),
                      );
                    },
                  ),
                ),
      // Step 12 — the + button
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add),
      ),
    );
  }
}