import 'package:sqflite/sqflite.dart';                          // the SQLite tools: openDatabase, query, insert, update, delete
import 'package:path/path.dart' as p;                           // p.join (glues a folder and a file name into one correct path)
import 'package:campus_buddy_kict/models/note.dart';            // so this file knows what a Note looks like

class NotesDb {                                                 // the ONLY class that talks to the database. Screens just call its methods
  // Singleton: one shared instance, private constructor.
  static final NotesDb instance = NotesDb._();                  // the one shared object the whole app uses, written as NotesDb.instance
  NotesDb._();                                                  // private constructor (the _ ), so no other file can create a second one

  Database? _db;                                                // the open database. ? means it's null until something first needs it
  Future<Database> get database async => _db ??= await _open(); // ??= means "only if null": open it the first time, reuse it after that

  Future<Database> _open() async {                              // opens the database file (and creates it if it doesn't exist)
    final dbFolder = await getDatabasesPath();                  // ask the phone for this app's private database folder
    return openDatabase(                                        // open the file and give back the connection
      p.join(dbFolder, 'campus_buddy_kict.db'),                 // folder + file name = the full path of the database
      version: 2,                                               // raised from 1 to 2, so phones with the old database run onUpgrade
      onCreate: (db, version) async {                           // runs only when the file does not exist yet
        await db.execute('''
          CREATE TABLE notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');                                                   // run the SQL above. ''' lets the text span many lines
        await _createProfile(db);                               // new installs: make the profile table too
      },
      onUpgrade: (db, oldVersion, newVersion) async {           // runs when the phone has an older version of the database
        if (oldVersion < 2) await _createProfile(db);           // coming from version 1 → add the missing table. Notes are not touched
      },                                                       
    );                                                        
  }                                                            

  Future<List<Note>> listAll() async {                          // READ: give back every note
    final db = await database;                                  // get the open database (opens it if this is the first use)
    final rows = await db.query('notes', orderBy: 'updated_at DESC'); // SELECT * FROM notes, newest first (DESC = descending)
    return rows.map(Note.fromRow).toList();                     // turn every row (a Map) into a Note, then make a list
  }                                                           

  Future<int> insert(Note n) async =>                           // CREATE: add a new note. Gives back the id the database chose
      (await database).insert('notes', n.toRow());              // INSERT INTO notes, using the Map from toRow()

  Future<List<Note>> search(String q) async {                   // Step 5: find notes containing the text q
    final db = await database;                                  // get the open database
    final rows = await db.query('notes',                        // look in the notes table…
        where: 'title LIKE ? OR body LIKE ?',                   // …for rows where the title OR the body contains the text. Each ? is a blank to fill
        whereArgs: ['%$q%', '%$q%'],                            // fills the two ? blanks safely. % means "anything can be here"
        orderBy: 'updated_at DESC');                            // newest first
    return rows.map(Note.fromRow).toList();                     // rows → list of Notes
  }                                                           

  Future<void> update(Note n) async =>                          // UPDATE: save changes to an existing note
      (await database).update('notes', n.toRow(),               // write the new title, body and date…
          where: 'id = ?', whereArgs: [n.id]);                  // …only on the row with this id. WITHOUT where: EVERY note gets overwritten

  Future<void> delete(int id) async =>                          // DELETE: remove one note
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]); // only the row with this id. WITHOUT where: ALL notes are deleted

  Future<void> _createProfile(Database db) => db.execute('''
        CREATE TABLE profile (
          id INTEGER PRIMARY KEY,
          nickname TEXT NOT NULL,
          bio TEXT NOT NULL,
          matric TEXT NOT NULL
        )
      ''');                                                     // makes the profile table. A separate method, because two places use it

  Future<Map<String, dynamic>?> loadProfile() async {           // read the saved profile, or null if nothing was saved yet
    final db = await database;                                  // get the open database
    final rows = await db.query('profile', where: 'id = ?', whereArgs: [1]); // look for the one row, id 1
    return rows.isEmpty ? null : rows.first;                    // nothing saved → null. Otherwise give back that row
  }

  Future<void> saveProfile(String nickname, String bio, String matric) async => // save the profile
      (await database).insert('profile',                        // write into the profile table
          {'id': 1, 'nickname': nickname, 'bio': bio, 'matric': matric}, // always id 1, so there is only ever one row
          conflictAlgorithm: ConflictAlgorithm.replace);        // row 1 already exists? Replace it. WITHOUT this: the second save crashes
}                                                             