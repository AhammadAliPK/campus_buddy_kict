// Week 11 (Steps 7-23): Notes backed by SQLite.
// StatefulWidget with the Week 8 loading shape (flag + list + one
// refresh method): _reload() loads listAll() — or search(q) while the
// AppBar search field is open (Step 23). Rows show title/body/date,
// tap to edit, swipe (Dismissible) to delete, pull to refresh.
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/screens/note_editor_screen.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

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

  Future<void> _reload() async {
    setState(() => _loading = true);
    try {
      final notes = _query.isEmpty
          ? await NotesDb.instance.listAll()
          : await NotesDb.instance.search(_query);
      if (!mounted) return;
      setState(() {
        _notes = notes;
        _loading = false;
      });
    } catch (_) {
      // No database plugin (e.g. bare widget test): show the empty
      // state instead of crashing the tab.
      if (!mounted) return;
      setState(() {
        _notes = [];
        _loading = false;
      });
    }
  }

  Future<void> _onSearchChanged(String q) async {
    setState(() => _query = q.trim());
    try {
      final notes = q.trim().isEmpty
          ? await NotesDb.instance.listAll()
          : await NotesDb.instance.search(q.trim());
      if (!mounted) return;
      setState(() => _notes = notes);
    } catch (_) {
      if (!mounted) return;
      setState(() => _notes = []);
    }
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) {
        _searchCtrl.clear();
        _query = '';
      }
    });
    if (!_searching) _reload();
  }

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
        title: _searching
            ? TextField(
                controller: _searchCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search notes…',
                  border: InputBorder.none,
                ),
                onChanged: _onSearchChanged,
              )
            : const Text('My notes'),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            tooltip: _searching ? 'Close search' : 'Search notes',
            onPressed: _toggleSearch,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notes.isEmpty
          ? Center(
              child: Text(
                _query.isEmpty ? 'No notes yet' : 'No notes match "$_query"',
              ),
            )
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView.builder(
                itemCount: _notes.length,
                itemBuilder: (context, i) {
                  final note = _notes[i];
                  return Dismissible(
                    key: ValueKey(note.id), // identity, never position
                    onDismissed: (_) async {
                      await NotesDb.instance.delete(note.id!);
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
