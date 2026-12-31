import 'package:flutter/material.dart';                         // load Flutter widgets
import 'package:campus_buddy_kict/models/note.dart';            // so this screen knows what a Note is
import 'package:campus_buddy_kict/services/notes_db.dart';      // so this screen can ask the database for notes
import 'package:campus_buddy_kict/screens/note_editor_screen.dart'; // so this screen can open the editor

class NotesScreen extends StatefulWidget {                      // Stateful = list of notes changes
  const NotesScreen({super.key});                               // the constructor. shell_screen.dart uses it

  @override
  State<NotesScreen> createState() => _NotesScreenState();      // connect this screen to its State class below
}

class _NotesScreenState extends State<NotesScreen> {            // holds the data that can change
  List<Note> _notes = [];                                       // the notes on screen
  bool _loading = true;                                         // true = still reading the database
  bool _searching = false;                                      // is the search box open?

  @override
  void initState() {                                            // runs once, when the screen is created
    super.initState();                                          // Flutter's own setup first
    _reload();                                                  // read the notes straight away
  }

  Future<void> _reload() async {                                // reads all notes again and redraws the screen
    setState(() => _loading = true);                            // show the spinner while reading
    final notes = await NotesDb.instance.listAll();             // ask the database for every note
    setState(() {                                               // redraw with…
      _notes = notes;                                           // …the notes we just read
      _loading = false;                                         // …and no spinner
    });
  }

  Future<void> _openEditor([Note? existing]) async {            // Step 12: opens the editor. [ ] = the note is optional
    final saved = await Navigator.push<bool>(                   // Step 19: open it and WAIT for its answer (true, or null if you pressed back)
      context,                                                  // where we are now
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: existing)), // the page to open, with the note if there is one
    );
    if (saved == true) _reload();                               // Step 19: only reload if something was saved. Pressing back skips it
  }

  Future<void> _search(String q) async {                        // q = what you typed so far
    final notes = await NotesDb.instance.search(q);             // ask the database for matching notes only
    setState(() => _notes = notes);                             // show just those
  }

  @override
  Widget build(BuildContext context) {                          // draws the screen
    return Scaffold(                                            // the basic page
      appBar: AppBar(                                           // the top bar
        title: _searching                                       // are we searching?
            ? TextField(                                        // if yes → the title becomes a search box
                autofocus: true,                                // open the keyboard straight away
                decoration: const InputDecoration(hintText: 'Search notes'), // the grey hint text
                onChanged: _search,                             // run _search every time a letter changes
              )
            : const Text('My notes'),                           // if not → the normal title
        actions: [                                              // buttons on the right
          IconButton(                                           // the search / close button
            icon: Icon(_searching ? Icons.close : Icons.search), // X while searching, magnifying glass otherwise
            onPressed: () {                                     // when tapped…
              setState(() => _searching = !_searching);         // …switch search on or off
              if (!_searching) _reload();                       // just closed it? Show all the notes again
            },
          ),
        ],
      ),
      body: _loading                                            // still reading?
          ? const Center(child: CircularProgressIndicator())    // yes → spinner
          : _notes.isEmpty                                      // no → is the list empty?
              ? const Center(child: Text('No notes yet'))       // empty → a friendly message
              : RefreshIndicator(                               // Step 21: lets you pull the list down to refresh
                  onRefresh: _reload,                           // what to do when pulled: read the database again
                  child: ListView.builder(                      // the scrolling list
                    itemCount: _notes.length,                   // how many rows
                    itemBuilder: (context, i) {                 // Step 11: builds row number i
                      final note = _notes[i];                   // the note for this row
                      return Dismissible(                       // Step 20: makes the row swipeable
                        key: ValueKey(note.id),                 // the row's name tag. If you use the position instead, the wrong note can disappear
                        onDismissed: (_) async {                // runs after the row is swiped away
                          await NotesDb.instance.delete(note.id!); // delete it from the database. ! = it surely has an id, because it came from the database
                          await _reload();                      // read the list again, so the screen matches the database
                        },
                        background: Container(color: Colors.red), // the red colour behind the row while you swipe
                        child: ListTile(                        // the row itself
                          title: Text(note.title,               // the note's title
                              maxLines: 1, overflow: TextOverflow.ellipsis), // one line only. If too long, end with …
                          subtitle: Text('${note.body}\n${note.updatedAt}', // the body, then the date on a new line (\n)
                              maxLines: 2, overflow: TextOverflow.ellipsis), // two lines at most
                          isThreeLine: true,                    // makes the row tall enough for title + 2 lines
                          onTap: () => _openEditor(note),       // Step 18: tap a row → open the editor with this note
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(               // Step 12: the round + button
        onPressed: () => _openEditor(),                         // no note given → the editor starts empty
        child: const Icon(Icons.add),                           // the + icon
      ),
    );
  }
}