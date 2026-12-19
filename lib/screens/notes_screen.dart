// <- UPDATE (Week 11) — replaces the Week 6 "coming soon" stub
import 'dart:async'; // Timer, for the search debounce

import 'package:flutter/foundation.dart'; // kDebugMode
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
  bool _loading = true; // only the FIRST load shows the big spinner
  String? _error; // not in the lab: e.g. SQLite missing on web/Windows

  // Step 23: search
  bool _searching = false;
  String _query = '';
  final _searchCtrl = TextEditingController();
  Timer? _debounce; // bonus: wait for a typing pause before searching
  int _requestNo = 0; // lets us ignore late answers from older searches

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // Step 9, upgraded:
  // - no `_loading = true` here: the lab's version swaps the whole list for
  //   a spinner on every reload — even pull-to-refresh, whose own spinner
  //   then vanishes mid-pull
  // - while searching, reload the SEARCH (else saving/deleting would bring
  //   back the full list under your search box)
  Future<void> _reload() async {
    final myRequest = ++_requestNo;
    try {
      final q = _query.trim();
      final notes = q.isEmpty
          ? await NotesDb.instance.listAll()
          : await NotesDb.instance.search(q);
      // typing "ab" fast: the "a" answer may arrive after the "ab" one
      if (!mounted || myRequest != _requestNo) return;
      setState(() {
        _notes = notes;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted || myRequest != _requestNo) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  // Step 23: every change searches — after a 300 ms pause (bonus debounce)
  void _onSearchChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _query = q;
      _reload();
    });
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (!_searching) {
      _debounce?.cancel();
      _searchCtrl.clear();
      _query = '';
      _reload(); // back to every note
    }
  }

  // Step 12 + Step 19: [Note? existing] — square brackets = optional.
  // No note = new note; a note = edit it. Reload only on a real save.
  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: existing)),
    );
    if (saved == true) _reload(); // only when something changed
  }

  // Step 20, upgraded: the lab awaits the delete BEFORE removing the row,
  // but a swiped-away Dismissible must leave the list straight away
  // ("A dismissed Dismissible widget is still part of the tree" otherwise)
  Future<void> _delete(Note note) async {
    setState(() => _notes.remove(note));
    try {
      await NotesDb.instance.delete(note.id!); // on screen = has an id
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not delete: $e')));
      }
    }
    _reload();
  }

  // Step 11 shows `${note.updatedAt}` = "2026-12-19 14:03:22.123456";
  // this reads better: "19 Dec 2026, 14:03"
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  String _when(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day} ${_months[d.month - 1]} ${d.year}, '
        '${two(d.hour)}:${two(d.minute)}';
  }

  // Step 10 (+ 11, 18, 20, 21, 23)
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Step 23: while searching, the title IS the search box
        title: _searching
            ? TextField(
                controller: _searchCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search notes',
                  border: InputBorder.none,
                ),
                onChanged: _onSearchChanged,
              )
            // ← NEW (W11 homework 3): hidden door to the debug screen —
            // long-press the title; only in debug builds, never for users
            : GestureDetector(
                onLongPress: kDebugMode
                    ? () => Navigator.pushNamed(context, '/debug-db')
                    : null,
                child: const Text('My notes'),
              ),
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
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  "Couldn't open the notes database.\n"
                  'Notes need the Android/iPhone app.\n\n$_error',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : _notes.isEmpty
          ? Center(
              child: Text(
                _query.trim().isEmpty
                    ? 'No notes yet'
                    : 'No notes match "${_query.trim()}"',
              ),
            )
          // Step 21: pull to refresh
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView.builder(
                itemCount: _notes.length,
                itemBuilder: (context, i) {
                  final note = _notes[i]; // one row = one Note object
                  // Step 20: swipe to delete
                  return Dismissible(
                    key: ValueKey(note.id), // identity, never the position
                    direction: DismissDirection.endToStart, // swipe left
                    background: Container(
                      color: Colors.red,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) => _delete(note),
                    child: ListTile(
                      title: Text(
                        note.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${note.body}\n${_when(note.updatedAt)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      isThreeLine: true,
                      onTap: () => _openEditor(note), // Step 18: edit mode
                    ),
                  );
                },
              ),
            ),
      // Step 12: the + button
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        tooltip: 'New note',
        child: const Icon(Icons.add),
      ),
    );
  }
}
