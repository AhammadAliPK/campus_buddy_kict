// Muhammad Naqib bin Rosli · 2310795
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

  // Part D: search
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

  // load from the database (respects the current search)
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

  // Part D: called on every keystroke (no spinner, so it feels instant)
  Future<void> _runSearch(String q) async {
    _query = q.trim();
    final notes = _query.isEmpty
        ? await NotesDb.instance.listAll()
        : await NotesDb.instance.search(_query);
    if (!mounted) return;
    setState(() => _notes = notes);
  }

  void _closeSearch() {
    setState(() {
      _searching = false;
      _query = '';
      _searchCtrl.clear();
    });
    _reload();
  }

  // [Note? existing]: no note = new, a note = edit
  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: existing)),
    );
    if (saved == true) _reload(); // only reload when something changed
  }

  String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day}/${d.month}/${d.year} ${two(d.hour)}:${two(d.minute)}';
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
                  hintText: 'Search notes...',
                  border: InputBorder.none,
                ),
                onChanged: _runSearch,
              )
            : const Text('My notes'),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            tooltip: _searching ? 'Close search' : 'Search',
            onPressed: _searching
                ? _closeSearch
                : () => setState(() => _searching = true),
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
                      final note = _notes[i]; // one row = one Note
                      return Dismissible(
                        key: ValueKey(note.id), // identity, never position
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child:
                              const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) async {
                          // remove from the screen FIRST, then the database
                          setState(() => _notes.removeAt(i));
                          await NotesDb.instance.delete(note.id!);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text('"${note.title}" deleted')),
                          );
                        },
                        child: ListTile(
                          title: Text(note.title,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                              '${note.body}\n${_fmt(note.updatedAt)}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          isThreeLine: true,
                          onTap: () => _openEditor(note),
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New note',
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add),
      ),
    );
  }
}