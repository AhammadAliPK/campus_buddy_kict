import 'package:flutter/material.dart';

import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/screens/note_editor_screen.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

/// Week 10: SQLite notes with add, edit, delete/undo, search and refresh.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key, this.store});

  /// Injectable storage; defaults to [NotesDb.instance].
  final NotesStore? store;

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  late final NotesStore _store;
  final _searchCtrl = TextEditingController();

  List<Note> _notes = const [];
  bool _loading = true;
  String? _error;
  String _query = '';
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? NotesDb.instance;
    _load(showSpinner: false);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool showSpinner = true}) async {
    final token = ++_loadToken;
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final query = _query.trim();
      final notes = query.isEmpty
          ? await _store.listAll()
          : await _store.search(query);
      if (!mounted || token != _loadToken) {
        return;
      }
      setState(() {
        _notes = notes;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || token != _loadToken) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Could not load notes.\n$error';
      });
    }
  }

  void _onSearchChanged(String value) {
    _query = value;
    _load();
  }

  void _clearSearch() {
    _searchCtrl.clear();
    _query = '';
    _load();
  }

  Future<void> _openEditor([Note? note]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(note: note, store: _store),
      ),
    );
    if (saved == true && mounted) {
      await _load(showSpinner: false);
    }
  }

  Future<void> _deleteNote(Note note) async {
    final index = _notes.indexOf(note);
    if (index == -1) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _notes = List.of(_notes)..removeAt(index));

    try {
      final id = note.id;
      if (id != null) {
        await _store.delete(id);
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text('Could not delete note: $error')),
      );
      await _load(showSpinner: false);
      return;
    }

    if (!mounted) {
      return;
    }
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted "${note.title}"'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () => _restoreNote(note),
        ),
      ),
    );
  }

  Future<void> _restoreNote(Note note) async {
    try {
      await _store.insert(note);
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not restore note: $error')));
    }
    if (mounted) {
      await _load(showSpinner: false);
    }
  }

  String _formatTimestamp(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My notes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh notes',
            onPressed: () => _load(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        tooltip: 'Add note',
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search notes',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'Clear search',
                        onPressed: _clearSearch,
                      ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_notes.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: () => _load(showSpinner: false),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
        itemCount: _notes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final note = _notes[index];
          final preview = note.body.trim();
          return Dismissible(
            key: ValueKey(note.id ?? ObjectKey(note)),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 24),
              decoration: BoxDecoration(
                color: Colors.red.shade400,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            onDismissed: (_) => _deleteNote(note),
            child: Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.sticky_note_2_outlined),
                title: Text(
                  note.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (preview.isNotEmpty)
                      Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 4),
                    Text(
                      _formatTimestamp(note.updatedAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                isThreeLine: preview.isNotEmpty,
                onTap: () => _openEditor(note),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    final searching = _query.trim().isNotEmpty;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(searching ? Icons.search_off : Icons.note_add_outlined, size: 64),
        const SizedBox(height: 12),
        Text(
          searching
              ? 'No notes match your search.'
              : 'No notes yet. Tap + to add your first note.',
          textAlign: TextAlign.center,
        ),
        if (searching) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _clearSearch,
            child: const Text('Clear search'),
          ),
        ],
      ],
    );
    return RefreshIndicator(
      onRefresh: () => _load(showSpinner: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.15),
          content,
        ],
      ),
    );
  }
}
