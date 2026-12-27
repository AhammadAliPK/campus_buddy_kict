
import 'package:flutter/material.dart';
import '../models/note.dart';
import '../services/notes_db.dart';
import 'note_editor_screen.dart';
import 'database_debug_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<Note> _notes = [];
  bool _loading = true;
  bool _searching = false;

  final TextEditingController _searchController =
  TextEditingController();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final notes = await NotesDb.instance.listAll();

    if (!mounted) return;

    setState(() {
      _notes = notes;
      _loading = false;
    });
  }

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();

    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final year = localDate.year;

    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');

    return '$day/$month/$year • $hour:$minute';
  }

  Future<void> _openEditor([Note? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(note: existing),
      ),
    );

    if (saved == true) {
      await _reload();
    }
  }

  Future<void> _searchNotes(String query) async {
    final notes = query.trim().isEmpty
        ? await NotesDb.instance.listAll()
        : await NotesDb.instance.search(query.trim());

    if (!mounted) return;

    setState(() {
      _notes = notes;
    });
  }

  // PIN OR UNPIN NOTE
  Future<void> _togglePin(Note note) async {
    final updatedNote = Note(
      id: note.id,
      title: note.title,
      body: note.body,
      updatedAt: note.updatedAt,
      pinned: !note.pinned,
    );

    await NotesDb.instance.update(updatedNote);

    if (!mounted) return;

    await _reload();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search notes...',
            border: InputBorder.none,
          ),
          onChanged: _searchNotes,
        )
            : const Text('My Notes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.storage),
            tooltip: 'Database Debug',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DatabaseDebugScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(
              _searching ? Icons.close : Icons.search,
            ),
            tooltip: _searching ? 'Close Search' : 'Search Notes',
            onPressed: () {
              setState(() {
                _searching = !_searching;

                if (!_searching) {
                  _searchController.clear();
                }
              });

              if (!_searching) {
                _searchNotes('');
              }
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : _notes.isEmpty
          ? const Center(
        child: Text('No notes yet.'),
      )
          : RefreshIndicator(
        onRefresh: _reload,
        child: ListView.builder(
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                ),
                child: const Icon(
                  Icons.delete,
                  color: Colors.white,
                ),
              ),
              onDismissed: (direction) async {
                await NotesDb.instance.delete(note.id!);
                await _reload();
              },
              child: ListTile(
                onTap: () => _openEditor(note),
                title: Text(
                  note.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(note.body),
                    const SizedBox(height: 6),
                    Text(
                      'Last updated: ${_formatDate(note.updatedAt)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                trailing: IconButton(
                  icon: Icon(
                    note.pinned
                        ? Icons.push_pin
                        : Icons.push_pin_outlined,
                    color: note.pinned
                        ? Colors.orange
                        : Colors.grey,
                  ),
                  tooltip: note.pinned
                      ? 'Unpin Note'
                      : 'Pin Note',
                  onPressed: () => _togglePin(note),
                ),
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        tooltip: 'Add Note',
        child: const Icon(Icons.add),
      ),
    );
  }
}
