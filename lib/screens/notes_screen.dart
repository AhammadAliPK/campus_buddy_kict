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
  bool _searching = false;

  final _searchCtrl = TextEditingController();

  int _requestId = 0;
  String? _error;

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
    final requestId = ++_requestId;
    final query = _searchCtrl.text.trim();

    try {
      final notes = query.isEmpty
          ? await NotesDb.instance.listAll()
          : await NotesDb.instance.search(query);

      if (!mounted || requestId != _requestId) return;

      setState(() {
        _notes = notes;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;

      setState(() {
        _loading = false;
        _error = 'Unable to load notes: $e';
      });
    }
  }

  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: existing)),
    );

    if (!mounted) return;

    if (saved == true) {
      await _reload();
    }
  }

  Future<void> _deleteNote(Note note) async {
    _requestId++;

    setState(() {
      _notes.removeWhere((n) => n.id == note.id);
    });

    try {
      await NotesDb.instance.delete(note.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Note deleted')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to delete note: $e')));
    }

    if (mounted) {
      await _reload();
    }
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;

      if (!_searching) {
        _searchCtrl.clear();
      }
    });

    _reload();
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
                onChanged: (_) => _reload(),
              )
            : const Text('My Notes'),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  TextButton(onPressed: _reload, child: const Text('Retry')),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _reload,
              child: _notes.isEmpty
                  ? LayoutBuilder(
                      builder: (context, constraints) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(
                              height: constraints.maxHeight,
                              child: Center(
                                child: Text(
                                  _searchCtrl.text.trim().isEmpty
                                      ? 'No notes yet'
                                      : 'No matching notes',
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _notes.length,
                      itemBuilder: (context, index) {
                        final note = _notes[index];

                        return Dismissible(
                          key: ValueKey(note.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            color: Colors.red,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) {
                            _deleteNote(note);
                          },
                          child: ListTile(
                            leading: const Icon(Icons.sticky_note_2_outlined),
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
