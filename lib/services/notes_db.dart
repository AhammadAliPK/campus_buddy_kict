import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';

/// Week 11 — the ONLY class that talks SQL. Screens just call its methods.
class NotesDb {
  // Singleton: one shared instance, private constructor.
  static final NotesDb instance = NotesDb._();
  NotesDb._();

  Database? _db;
  Future<Database> get database async => _db ??= await _open();

  static const _createNotes = '''
    CREATE TABLE notes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''';

  // Step 24 — one row (id = 1) holds the profile
  static const _createProfile = '''
    CREATE TABLE profile (
      id INTEGER PRIMARY KEY,
      nickname TEXT NOT NULL,
      bio TEXT NOT NULL,
      matric TEXT NOT NULL
    )
  ''';

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath(); // app-private folder
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 2, // was 1 — bumped for the profile table
      onCreate: (db, version) async {
        // fresh install: create everything
        await db.execute(_createNotes);
        await db.execute(_createProfile);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // existing install on version 1: add the new table, keep the notes
        if (oldVersion < 2) await db.execute(_createProfile);
      },
    );
  }

  // ---------- notes ----------

  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());

  Future<List<Note>> search(String q) async {
    final db = await database;
    final rows = await db.query(
      'notes',
      where: 'title LIKE ? OR body LIKE ?',
      whereArgs: ['%$q%', '%$q%'],
      orderBy: 'updated_at DESC',
    );
    return rows.map(Note.fromRow).toList();
  }

  Future<void> update(Note n) async => (await database).update(
        'notes',
        n.toRow(),
        where: 'id = ?',
        whereArgs: [n.id],
      );

  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);

  // ---------- profile (Step 24) ----------

  /// The saved profile row, or null if nothing saved yet.
  Future<Map<String, Object?>?> loadProfile() async {
    final rows = await (await database)
        .query('profile', where: 'id = ?', whereArgs: [1]);
    return rows.isEmpty ? null : rows.first;
  }

  /// Insert the row the first time, overwrite it after that.
  Future<void> saveProfile({
    required String nickname,
    required String bio,
    required String matric,
  }) async {
    await (await database).insert(
      'profile',
      {'id': 1, 'nickname': nickname, 'bio': bio, 'matric': matric},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}