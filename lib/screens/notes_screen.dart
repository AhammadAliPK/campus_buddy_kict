import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/screens/note_editor_screen.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:flutter/material.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<Note> _notes = [];
  bool _loading = true;
  bool _loadFailed = false;
  bool _searching = false;
  String _query = '';
  int _loadRequest = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload({bool showLoading = true}) async {
    final request = ++_loadRequest;
    final query = _query;
    if (showLoading) setState(() => _loading = true);
    try {
      final db = NotesDb.instance;
      final notes = query.isEmpty ? await db.listAll() : await db.search(query);
      if (!mounted || request != _loadRequest) return;
      setState(() {
        _notes = notes;
        _loadFailed = false;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _loadRequest) return;
      setState(() {
        _loadFailed = true;
        _loading = false;
      });
    }
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (!_searching) {
      _query = '';
      _reload();
    }
  }

  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: existing)),
    );
    if (saved == true && mounted) await _reload();
  }

  Future<bool> _deleteNote(Note note) async {
    try {
      await NotesDb.instance.delete(note.id!);
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete note. Try again.')),
        );
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Search notes'),
                onChanged: (query) {
                  _query = query.trim();
                  _reload(showLoading: false);
                },
              )
            : const Text('My notes'),
        actions: [
          IconButton(
            onPressed: _toggleSearch,
            tooltip: _searching ? 'Close search' : 'Search notes',
            icon: Icon(_searching ? Icons.close : Icons.search),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadFailed
          ? Center(
              child: TextButton(
                onPressed: _reload,
                child: const Text('Could not load notes. Retry'),
              ),
            )
          : RefreshIndicator(
              onRefresh: _reload,
              child: _notes.isEmpty
                  ? CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Text(
                              _query.isEmpty
                                  ? 'No notes yet'
                                  : 'No matching notes',
                            ),
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _notes.length,
                      itemBuilder: (context, index) {
                        final note = _notes[index];
                        return Dismissible(
                          key: ValueKey(note.id),
                          direction: DismissDirection.endToStart,
                          background: Container(color: Colors.red),
                          confirmDismiss: (_) => _deleteNote(note),
                          onDismissed: (_) {
                            setState(() {
                              _notes.removeWhere((item) => item.id == note.id);
                            });
                            _reload();
                          },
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
        tooltip: 'Add note',
        child: const Icon(Icons.add),
      ),
    );
  }
}
