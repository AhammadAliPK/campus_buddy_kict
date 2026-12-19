// <- ADD (Week 11 Steps 13–17) — the whole file is new
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, this.note});
  final Note? note; // null = new note

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  // Step 14: one controller per field, seeded from the note ('' = new)
  late final _titleCtrl = TextEditingController(text: widget.note?.title ?? '');
  late final _bodyCtrl = TextEditingController(text: widget.note?.body ?? '');
  final _formKey = GlobalKey<FormState>();
  bool _saving = false; // not in the lab: stops a double-tap saving twice

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  // Step 16: widget.note == null decides insert vs update; the id rides
  // along when editing so UPDATE hits the right row.
  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final note = Note(
      id: widget.note?.id,
      title: _titleCtrl.text.trim(),
      body: _bodyCtrl.text.trim(),
      updatedAt: DateTime.now(),
    );
    try {
      if (widget.note == null) {
        await NotesDb.instance.insert(note);
      } else {
        await NotesDb.instance.update(note);
      }
      if (mounted) Navigator.pop(context, true); // true = "I saved"
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  // Step 15 + 17
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.note == null ? 'New note' : 'Edit note'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: 'Save',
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
              decoration: const InputDecoration(labelText: 'Title'),
              textCapitalization: TextCapitalization.sentences,
              validator: (v) =>
                  (v?.trim().isEmpty ?? true) ? 'Title required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              // Step 17: the body field
              controller: _bodyCtrl,
              maxLines: 10,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Note',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
