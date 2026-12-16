import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/screens/note_edit_screen.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

/// Week 11 — notes that survive a restart, stored in SQLite.
/// The database is the source of truth; _notes is only a copy of what is
/// on screen, so after every change we read it again (reload-after-mutate).
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<Note> _notes = [];
  bool _loading = true; // first read — milliseconds, but still show it
  String _query = ''; // the search box

  @override
  void initState() {
    super.initState();
    _reload(); // edit-heavy screen: load into State, not a FutureBuilder
  }

  Future<void> _reload() async {
    final notes = _query.isEmpty
        ? await NotesDb.instance.listAll()
        : await NotesDb.instance.search(_query);
    if (!mounted) return;
    setState(() {
      _notes = notes;
      _loading = false;
    });
  }

  /// New note (note == null) or edit an existing one.
  Future<void> _openEditor([Note? note]) async {
    final saved = await Navigator.push<Note>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditScreen(note: note)),
    );
    if (saved == null) return; // backed out without saving
    if (saved.id == null) {
      await NotesDb.instance.insert(saved);
    } else {
      await NotesDb.instance.update(saved);
    }
    await _reload();
  }

  Future<void> _delete(Note note) async {
    await NotesDb.instance.delete(note.id!);
    await _reload();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"${note.title}" deleted'),
          action: SnackBarAction(
            label: 'UNDO',
            // toRow() still has the old id, so the note comes back as itself
            onPressed: () async {
              await NotesDb.instance.insert(note);
              await _reload();
            },
          ),
        ),
      );
  }

  /// 16 Dec 2026, 21:05 -> '16/12 21:05'
  String _when(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day}/${d.month} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notes')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        tooltip: 'New note',
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search titles',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (text) {
                _query = text.trim();
                _reload();
              },
            ),
          ),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_notes.isEmpty) {
      return Center(
        child: Text(
          _query.isEmpty
              ? 'No notes yet — tap + to write one'
              : 'No note titles match "$_query"',
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80), // room for the + button
      itemCount: _notes.length,
      itemBuilder: (context, index) {
        final note = _notes[index];
        // Week 9 swipe-to-delete, now deleting from the database
        return Dismissible(
          key: ValueKey(note.id), // the DB id: unique and never shifts
          direction: DismissDirection.endToStart,
          background: Container(
            color: Colors.red.shade400,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          onDismissed: (_) {
            // take it off screen now; _delete then reloads from the DB
            setState(() => _notes.removeAt(index));
            _delete(note);
          },
          child: ListTile(
            leading: const Icon(Icons.sticky_note_2_outlined),
            title: Text(note.title),
            subtitle: Text(
              note.body.isEmpty ? _when(note.updatedAt) : note.body,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: note.body.isEmpty
                ? null
                : Text(
                    _when(note.updatedAt),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
            onTap: () => _openEditor(note),
          ),
        );
      },
    );
  }
}
