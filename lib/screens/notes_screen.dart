import 'package:campus_buddy_kict/models/note.dart'; // <- ADD
import 'package:campus_buddy_kict/services/notes_db.dart'; // <- ADD
import 'package:flutter/material.dart';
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
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    final notes = await NotesDb.instance.listAll();
    setState(() {
      _notes = notes;
      _loading = false;
    });
  }

  Future<void> _onSearchChanged(String query) async {
    final q = query.trim();
    final results = q.isEmpty
        ? await NotesDb.instance.listAll()
        : await NotesDb.instance.search(q);
    if (!mounted) return;
    setState(() => _notes = results);
  }

  void _toggleSearch() {
    if (_searching) {
      _searchCtrl.clear();
      setState(() => _searching = false);
      _reload();
    } else {
      setState(() => _searching = true);
    }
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
                  hintText: 'Search notes...',
                  border: InputBorder.none,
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
              ? Center(
                  child: Text(
                    _searching ? 'No matching notes' : 'No notes yet',
                  ),
                )

              : RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.builder(
                    itemCount: _notes.length,
                    itemBuilder: (context, i) {
                      final note = _notes[i];
                      return Dismissible(
                        key: ValueKey(note.id), // identity, never the position
                        onDismissed: (_) async {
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
