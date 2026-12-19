// <- ADD (Week 11 Steps 3–5, 24) — the whole file is new
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/models/course.dart'; // ← NEW (homework 1)
import 'package:campus_buddy_kict/data/courses.dart'; // ← NEW: first-run seed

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
      // ← CHANGED (homework 1): 1 -> 2 for the new courses table. Phones
      // that already have version 1 (your notes!) run onUpgrade instead of
      // onCreate — the exercise's pattern, now for real.
      version: 2,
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
        await _createCourses(db); // ← NEW: fresh installs get it at once
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // ← NEW: version 1 -> 2 adds a table and touches nothing else, so
        // every note and the profile survive the update
        if (oldVersion < 2) await _createCourses(db);
      },
    );
  }

  // ← NEW (homework 1). The table, and the sample courses put in ONCE, right
  // when it is created = the real "first run". (Seeding whenever the table
  // is empty would bring the samples back after you delete every course.)
  static Future<void> _createCourses(Database db) async {
    await db.execute('''
      CREATE TABLE courses (
        code TEXT PRIMARY KEY,         -- primary key = unique
        name TEXT NOT NULL,
        credit_hours INTEGER NOT NULL,
        day TEXT NOT NULL,
        time TEXT NOT NULL,
        venue TEXT NOT NULL,
        icon TEXT NOT NULL,
        instructor TEXT,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        enrolled INTEGER NOT NULL DEFAULT 0,
        reminder_on INTEGER NOT NULL DEFAULT 0,
        position INTEGER NOT NULL DEFAULT 0
      )
    ''');
    final seed = List.of(sampleCourses)
      ..sort(
        (a, b) => (Course.weekdays[a.day] ?? 8).compareTo(
          Course.weekdays[b.day] ?? 8,
        ),
      );
    final batch = db.batch();
    for (var i = 0; i < seed.length; i++) {
      batch.insert('courses', seed[i].toRow(i));
    }
    await batch.commit(noResult: true);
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

  // ---- ← NEW (homework 1): courses ----

  /// Every course, in your own (Week 9 drag) order.
  Future<List<Course>> loadCourses() async {
    final rows = await (await database).query('courses', orderBy: 'position');
    return rows.map(Course.fromRow).toList();
  }

  /// One course changed (star, enrolled, bell, edit): insert-or-replace
  /// its row. The code is the primary key, so this can't make a duplicate.
  Future<void> saveCourse(Course c, int position) async =>
      (await database).insert(
        'courses',
        c.toRow(position),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  /// The list's SHAPE changed (add, remove, undo, reorder): rewrite every
  /// row with its new position. A transaction = all of it or none of it,
  /// so a crash halfway can't leave half a list.
  Future<void> saveAllCourses(List<Course> courses) async {
    final copy = List.of(courses); // the list may change while we wait
    await (await database).transaction((txn) async {
      await txn.delete('courses');
      final batch = txn.batch();
      for (var i = 0; i < copy.length; i++) {
        batch.insert('courses', copy[i].toRow(i));
      }
      await batch.commit(noResult: true);
    });
  }

  /// "Clear all favourites" is one SQL statement, not a loop.
  Future<void> clearFavourites() async =>
      (await database).rawUpdate('UPDATE courses SET is_favorite = 0');

  // ---- ← NEW (homework 3): the debug screen ----

  static const tables = ['notes', 'courses', 'profile'];

  /// SELECT * FROM one of OUR tables. The name can't be a ? placeholder,
  /// so only names from the fixed list above are allowed in.
  Future<List<Map<String, Object?>>> dumpTable(String table) async {
    if (!tables.contains(table)) throw ArgumentError('unknown table $table');
    return (await database).rawQuery('SELECT * FROM $table');
  }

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
// Exercise in class — Migrations on paper (NOT active code). Adding
// `pinned INTEGER NOT NULL DEFAULT 0`. (Written for version 2 as the sheet
// asks; homework 1 has since used version 2 for the courses table, so in
// the real app this would be version 3 with `if (oldVersion < 3)`.)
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
