import 'package:flutter/material.dart';

import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

/// Add or edit a note. Pops `true` after a successful save.
class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, this.note, this.store});

  /// Existing note to edit, or `null` to create a new one.
  final Note? note;

  /// Injectable storage; defaults to [NotesDb.instance].
  final NotesStore? store;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final NotesStore _store;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? NotesDb.instance;
    _titleCtrl = TextEditingController(text: widget.note?.title ?? '');
    _bodyCtrl = TextEditingController(text: widget.note?.body ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);

    final existing = widget.note;
    final note = Note(
      id: existing?.id,
      title: _titleCtrl.text.trim(),
      body: _bodyCtrl.text.trim(),
      updatedAt: DateTime.now(),
    );

    try {
      if (existing == null) {
        await _store.insert(note);
      } else {
        if (existing.id == null) {
          throw StateError('Cannot update a note without an id');
        }
        await _store.update(note);
      }
      if (!mounted) {
        return;
      }
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save note: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.note != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit note' : 'New note'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: 'Save note',
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleCtrl,
              autofocus: !isEditing,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  (value?.trim().isEmpty ?? true) ? 'Title is required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bodyCtrl,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              minLines: 8,
              maxLines: null,
              decoration: const InputDecoration(
                labelText: 'Note',
                hintText: 'Write your note here...',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(isEditing ? 'Save changes' : 'Save note'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
