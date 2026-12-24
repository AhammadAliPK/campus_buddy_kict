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
  final _searchCtrl = TextEditingController();
  List<Note> _notes = [];
  bool _loading = true;
  bool _searching = false;
  String _query = '';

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
      final notes = _query.trim().isEmpty
          ? await NotesDb.instance.listAll()
          : await NotesDb.instance.search(_query.trim());
      if (!mounted) return;
      setState(() {
        _notes = notes;
        _loading = false;
      });
    } catch (e) {
      debugPrint('NotesScreen reload failed: $e');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: existing)),
    );
    if (saved == true) _reload();
  }

  Future<void> _onSearchChanged(String q) async {
    _query = q;
    if (q.trim().isEmpty) {
      await _reload();
      return;
    }
    try {
      final results = await NotesDb.instance.search(q.trim());
      if (!mounted) return;
      setState(() {
        _notes = results;
        _loading = false;
      });
    } catch (e) {
      debugPrint('NotesScreen search failed: $e');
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

  @override
  Widget build(BuildContext context) {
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
          ? const Center(child: Text('No notes yet'))
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView.builder(
                itemCount: _notes.length,
                itemBuilder: (context, i) {
                  final note = _notes[i];
                  return Dismissible(
                    key: ValueKey(note.id),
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
