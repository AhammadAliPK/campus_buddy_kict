import 'package:flutter/material.dart';                         // load Flutter widgets
import 'package:campus_buddy_kict/models/note.dart';            // so this file knows what a Note is
import 'package:campus_buddy_kict/services/notes_db.dart';      // so _save can write to the database

class NoteEditorScreen extends StatefulWidget {                 // Stateful = text fields change as you type
  const NoteEditorScreen({super.key, this.note});               // note is optional: leave it out for a new note
  final Note? note;                                             // the note to edit. null = new note

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState(); // connect to the State class below
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {  // holds the text fields and the save logic
  late final _titleCtrl =                                       // controls the title box. late = made on first use, when widget.note is available
      TextEditingController(text: widget.note?.title ?? '');    // starts with the old title, or empty for a new note
  late final _bodyCtrl =                                        // controls the body box
      TextEditingController(text: widget.note?.body ?? '');     // starts with the old body, or empty for a new note
  final _formKey = GlobalKey<FormState>();                      // a handle on the Form, so _save can tell it "check your fields"

  @override
  void dispose() {                                              // runs when the editor closes
    _titleCtrl.dispose();                                       // free the title controller's memory
    _bodyCtrl.dispose();                                        // free the body controller's memory
    super.dispose();                                            // Flutter's own cleanup, always last
  }

  Future<void> _save() async {                                  // Step 16: runs when the save icon is tapped
    if (!_formKey.currentState!.validate()) return;             // check the fields. If the title is empty, show the error and stop here
    final note = Note(                                          // build a Note from what was typed
      id: widget.note?.id,                                      // editing → keep the old id. New note → null, the database picks one
      title: _titleCtrl.text.trim(),                            // the title, without extra spaces at the ends
      body: _bodyCtrl.text.trim(),                              // the body, without extra spaces at the ends
      updatedAt: DateTime.now(),                                // the time now, so the newest note comes first in the list
    );
    if (widget.note == null) {                                  // were we given a note? No → it is a new one
      await NotesDb.instance.insert(note);                      // add a new row
    } else {                                                    // yes → we are editing
      await NotesDb.instance.update(note);                      // change the existing row
    }
    if (mounted) Navigator.pop(context, true);                  // close the editor and send back true = "I saved". mounted = the screen is still open
  }

  @override
  Widget build(BuildContext context) {                          // Step 15: draws the form
    return Scaffold(                                            // the basic page
      appBar: AppBar(                                           // the top bar
        title: Text(widget.note == null ? 'New note' : 'Edit note'), // the title depends on whether we were given a note
        actions: [                                              // buttons on the right of the top bar
          IconButton(icon: const Icon(Icons.save), onPressed: _save), // the save icon. A tap runs _save
        ],
      ),
      body: Form(                                               // groups the fields so they can be checked together
        key: _formKey,                                          // links this Form to the handle above. WITHOUT this: _save crashes
        child: ListView(                                        // scrolls, so the keyboard doesn't cover the fields
          padding: const EdgeInsets.all(16),                    // 16 pixels of space around the edge
          children: [                                           // the fields, top to bottom
            TextFormField(                                      // the title box
              controller: _titleCtrl,                           // its text lives in _titleCtrl
              decoration: const InputDecoration(labelText: 'Title'), // the small label
              validator: (v) =>                                 // the rule for this box. v = the text typed
                  (v?.trim().isEmpty ?? true) ? 'Title required' : null, // empty → show this error. null = the field is fine
            ),
            const SizedBox(height: 12),                         // a gap between the two boxes
            TextFormField(                                      // Step 17: the body box
              controller: _bodyCtrl,                            // its text lives in _bodyCtrl
              maxLines: 10,                                     // 10 lines tall
              keyboardType: TextInputType.multiline,            // the keyboard's Enter key makes a new line
              decoration: const InputDecoration(                // how the box looks
                  labelText: 'Note', border: OutlineInputBorder()), // a label and a border around it
            ),
          ],
        ),
      ),
    );
  }
}