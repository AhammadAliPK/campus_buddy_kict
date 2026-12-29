
import 'package:material_ui/material_ui.dart';

import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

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
  static const Color turquoise = Color(0xFF009FA3);
  static const Color darkTurquoise = Color(0xFF007C80);

  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;

  final _formKey = GlobalKey<FormState>();

  bool _saving = false;

  bool get _isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();

    _titleCtrl = TextEditingController(
      text: widget.note?.title ?? '',
    );

    _bodyCtrl = TextEditingController(
      text: widget.note?.body ?? '',
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  // Save a new note or update an existing note.
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_saving) return;

    setState(() {
      _saving = true;
    });

    try {
      final note = Note(
        id: widget.note?.id,
        title: _titleCtrl.text.trim(),
        body: _bodyCtrl.text.trim(),
        updatedAt: DateTime.now(),
      );

      if (_isEditing) {
        await NotesDb.instance.update(note);
      } else {
        await NotesDb.instance.insert(note);
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save note: $e'),
          backgroundColor: Colors.red,
        ),
      );

      setState(() {
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAFA),
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Note' : 'New Note',
        ),
        actions: [
          TextButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.save_outlined),
            label: const Text('Save'),
            style: TextButton.styleFrom(
              foregroundColor: turquoise,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Header.
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    turquoise,
                    darkTurquoise,
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.edit_note_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing
                              ? 'Update your note'
                              : 'Create a new note',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Write down your thoughts and ideas.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Note Title',
              style: TextStyle(
                color: darkTurquoise,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 10),

            TextFormField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 100,
              decoration: const InputDecoration(
                hintText: 'Enter your note title',
                prefixIcon: Icon(
                  Icons.title,
                  color: turquoise,
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Title is required';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            const Text(
              'Note Details',
              style: TextStyle(
                color: darkTurquoise,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 10),

            TextFormField(
              controller: _bodyCtrl,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              minLines: 8,
              maxLines: 15,
              decoration: const InputDecoration(
                hintText:
                    'Write your note here...',
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 150),
                  child: Icon(
                    Icons.notes_rounded,
                    color: turquoise,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_rounded),
                label: Text(
                  _isEditing ? 'Update Note' : 'Save Note',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: turquoise,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
