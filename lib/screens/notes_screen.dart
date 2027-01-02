import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/screens/note_editor_screen.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

/// Week 11: notes stored in SQLite — they survive the app being killed.
/// The database is the source of truth; _notes is just a cache of what's on
/// screen, reloaded after every change.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<Note> _notes = [];
  bool _loading = true;
  String? _error;

  // Step 23: search mode — the AppBar title becomes a TextField.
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

  /// Reads the list again — every note, or only matches while searching.
  Future<void> _reload() async {
    setState(() => _loading = _notes.isEmpty); // spinner only on first load
    try {
      final q = _searchCtrl.text.trim();
      final notes = _searching && q.isNotEmpty
          ? await NotesDb.instance.search(q)
          : await NotesDb.instance.listAll();
      if (!mounted) return;
      setState(() {
        _notes = notes;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not open your notes: $e';
      });
    }
  }

  // [Note? existing]: optional — none = new note, one = edit it.
  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: existing)),
    );
    if (saved == true) _reload(); // only when something changed
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) _searchCtrl.clear();
    });
    _reload();
  }

  /// 2027-01-02T14:05:33.123 -> "2 Jan 2027, 14:05"
  String _when(DateTime t) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.day} ${months[t.month - 1]} ${t.year}, '
        '${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final searchText = _searchCtrl.text.trim();
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search notes',
                  border: InputBorder.none,
                ),
                onChanged: (_) => _reload(), // every keystroke -> new query
              )
            : const Text('My notes'),
        actions: [
          // Homework 3: raw table view, debug builds only.
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.bug_report_outlined),
              tooltip: 'Raw notes table',
              onPressed: () => Navigator.pushNamed(context, '/debug/notes'),
            ),
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            tooltip: _searching ? 'Close search' : 'Search',
            onPressed: _toggleSearch,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New note',
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                )
              : _notes.isEmpty
                  ? Center(
                      child: Text(_searching && searchText.isNotEmpty
                          ? 'No notes match "$searchText"'
                          : 'No notes yet — tap + to add one'),
                    )
                  : RefreshIndicator(
                      onRefresh: _reload,
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: _notes.length,
                        itemBuilder: (context, i) {
                          final note = _notes[i]; // one row = one Note
                          return Dismissible(
                            key: ValueKey(note.id), // identity, never position
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Colors.red.shade400,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              child: const Icon(Icons.delete,
                                  color: Colors.white),
                            ),
                            onDismissed: (_) async {
                              // Drop it from the cache now so the dismissed
                              // row never comes back, then ask the DB.
                              setState(() => _notes.removeAt(i));
                              await NotesDb.instance.delete(note.id!);
                              await _reload();
                            },
                            child: ListTile(
                              title: Text(note.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              subtitle: Text(
                                  '${note.body.isEmpty ? '(no text)' : note.body}'
                                  '\n${_when(note.updatedAt)}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis),
                              isThreeLine: true,
                              onTap: () => _openEditor(note),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
