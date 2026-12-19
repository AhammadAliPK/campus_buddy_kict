// <- ADD (Week 11 Steps 3–5, 24) — the whole file is new
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';

class NotesDb {
  // Singleton: one shared instance, private constructor.
  static final NotesDb instance = NotesDb._();
  NotesDb._();

  Database? _db;
  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath(); // app-private folder
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 1,
      onCreate: (db, version) async {
        // Runs once, ever — first launch, no file yet.
        await db.execute('''
          CREATE TABLE notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        // Step 24: created here too, in version 1. If it were added to
        // onCreate later, phones that already have the file would never
        // run onCreate again -> "no such table: profile" (see the exercise
        // below for the proper fix: a new version + onUpgrade).
        await db.execute('''
          CREATE TABLE profile (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            nickname TEXT NOT NULL,
            bio TEXT NOT NULL,
            matric TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // ---- Step 4: the four operations — screens stay SQL-free ----

  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());

  // Step 5: search — LIKE '%q%' = "contains q". The ? placeholders carry
  // the value safely; never put $q inside the SQL text itself.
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

  // ---- Step 24: the profile — one row, always id = 1 ----

  /// null = never saved yet (the screen keeps its defaults).
  Future<({String nickname, String bio, String matric})?> loadProfile() async {
    final rows = await (await database).query(
      'profile',
      where: 'id = ?',
      whereArgs: [1],
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return (
      nickname: r['nickname'] as String,
      bio: r['bio'] as String,
      matric: r['matric'] as String,
    );
  }

  /// replace = insert the first time, overwrite row 1 after that
  Future<void> saveProfile({
    required String nickname,
    required String bio,
    required String matric,
  }) async => (await database).insert('profile', {
    'id': 1,
    'nickname': nickname,
    'bio': bio,
    'matric': matric,
  }, conflictAlgorithm: ConflictAlgorithm.replace);
}

// ===================================================================
// Exercise in class — Migrations on paper (NOT active code: the app
// stays at version 1). Adding `pinned INTEGER NOT NULL DEFAULT 0`:
//
// (a) CREATE TABLE for fresh installs (onCreate, now version: 2):
//
//       CREATE TABLE notes (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         title TEXT NOT NULL,
//         body TEXT NOT NULL,
//         updated_at TEXT NOT NULL,
//         pinned INTEGER NOT NULL DEFAULT 0
//       )
//
// (b) onUpgrade for phones that already have version 1 — adds the
//     column and keeps every note (old rows get pinned = 0):
//
//       return openDatabase(
//         p.join(dbFolder, 'campus_buddy_kict.db'),
//         version: 2,                       // was 1
//         onCreate: ...,                    // the (a) table
//         onUpgrade: (db, oldVersion, newVersion) async {
//           if (oldVersion < 2) {
//             await db.execute(
//               'ALTER TABLE notes ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0',
//             );
//           }
//         },
//       );
//
//     (`if (oldVersion < 2)` instead of one big block, so a later
//     version 3 can add its own `if (oldVersion < 3)` and a phone that
//     skipped an update still runs every step in order.)
//
// (c) A user's notes exist only on their phone — there is no other copy —
//     so an update that drops the table to "start fresh" destroys work
//     they can never get back, and they would rightly stop trusting
//     (and stop updating) the app.
// ===================================================================
