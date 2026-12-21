import 'package:flutter/material.dart';

import '../models/note.dart';
import '../services/notes_db.dart';

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.note,
  });

  final Note? note;

  @override
  State<NoteEditorScreen> createState() =>
      _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final _form = GlobalKey<FormState>();

  late final _title = TextEditingController(
    text: widget.note?.title ?? '',
  );

  late final _body = TextEditingController(
    text: widget.note?.body ?? '',
  );

  late bool _pinned = widget.note?.pinned ?? false;

  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();

    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);

    final note = Note(
      id: widget.note?.id,
      title: _title.text.trim(),
      body: _body.text.trim(),
      updatedAt: DateTime.now(),
      pinned: _pinned,
    );

    try {
      if (note.id == null) {
        // Create a new note.
        await NotesDb.instance.insert(note);
      } else {
        // Update an existing note.
        await NotesDb.instance.update(note);
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save the note. Please retry.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.note == null
              ? 'New note'
              : 'Edit note',
        ),

        actions: [
          IconButton(
            tooltip: 'Save',
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save),
          ),
        ],
      ),

      body: Form(
        key: _form,

        child: ListView(
          padding: const EdgeInsets.all(16),

          children: [
            TextFormField(
              controller: _title,

              decoration: const InputDecoration(
                labelText: 'Title',
              ),

              validator: (v) {
                return (v?.trim().isEmpty ?? true)
                    ? 'Title required'
                    : null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _body,

              maxLines: 10,

              keyboardType: TextInputType.multiline,

              decoration: const InputDecoration(
                labelText: 'Note',
                border: OutlineInputBorder(),
              ),
            ),

            // Week 11 exercise: pinned notes.
            SwitchListTile(
              title: const Text('Pin to top'),

              value: _pinned,

              onChanged: (v) {
                setState(() => _pinned = v);
              },
            ),
          ],
        ),
      ),
    );
  }
}