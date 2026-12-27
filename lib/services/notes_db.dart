import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/models/note.dart';

/// Week 11 — the database helper. One object owns the database file and
/// offers typed async methods; screens never see SQL.
///
/// It is a singleton (NotesDb.instance) so the app has ONE open handle and
/// one place where the tables are created.
///
/// Version 1 had only the notes table. Version 2 adds profile and courses.
class NotesDb {
  static final NotesDb instance = NotesDb._();
  NotesDb._(); // private constructor: nobody else can make a second one

  Database? _db;
  // Open the file the first time someone asks, then reuse it.
  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath(); // the app's private folder
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 2,
      // runs only when the file is created for the first time
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await _createProfileAndCourses(db);
      },
      // runs when the phone still has an older file. It only ADDS tables,
      // so the notes already saved by version 1 are kept.
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createProfileAndCourses(db);
      },
    );
  }

  Future<void> _createProfileAndCourses(Database db) async {
    // Step 24 — one row only, always id = 1
    await db.execute('''
      CREATE TABLE profile (
        id INTEGER PRIMARY KEY,
        nickname TEXT NOT NULL,
        bio TEXT NOT NULL,
        matric TEXT NOT NULL
      )
    ''');
    // Homework 1 — SQLite has no list or bool type, so days is one text
    // ('Tuesday,Thursday') and the flags are 0 / 1. position keeps the
    // order the user dragged the rows into.
    await db.execute('''
      CREATE TABLE courses (
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        credit_hours REAL NOT NULL,
        days TEXT NOT NULL,
        icon TEXT NOT NULL,
        time TEXT NOT NULL,
        venue TEXT NOT NULL,
        instructor TEXT,
        is_favorite INTEGER NOT NULL,
        enrolled INTEGER NOT NULL,
        reminder_on INTEGER NOT NULL,
        position INTEGER NOT NULL
      )
    ''');
  }

  /// SELECT * FROM notes ORDER BY updated_at DESC — newest first.
  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  /// Step 5 — notes whose title OR body contains the text.
  /// The ? keeps the user's text as a VALUE, never as SQL.
  Future<List<Note>> search(String text) async {
    final db = await database;
    final rows = await db.query(
      'notes',
      where: 'title LIKE ? OR body LIKE ?',
      whereArgs: ['%$text%', '%$text%'], // % = "anything" on both sides
      orderBy: 'updated_at DESC',
    );
    return rows.map(Note.fromRow).toList();
  }

  /// INSERT — returns the id the database gave the new row.
  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());

  /// UPDATE ... WHERE id = ?
  Future<void> update(Note n) async => (await database).update(
    'notes',
    n.toRow(),
    where: 'id = ?',
    whereArgs: [n.id],
  );

  /// DELETE ... WHERE id = ?
  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);

  /// Homework 3 — the raw rows, exactly as SQLite stores them.
  Future<List<Map<String, dynamic>>> rawNotes() async =>
      (await database).rawQuery('SELECT * FROM notes');

  /// The saved profile row, or null if it was never edited.
  Future<Map<String, dynamic>?> loadProfile() async {
    final rows = await (await database).query('profile', where: 'id = 1');
    return rows.isEmpty ? null : rows.first;
  }

  /// replace = insert the first time, overwrite row 1 every time after.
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

  /// Homework 1 — every saved course, in the user's own order.
  Future<List<Course>> loadCourses() async {
    final rows = await (await database).query('courses', orderBy: 'position');
    return rows.map(Course.fromRow).toList();
  }

  /// Writes the whole list again. It is only a handful of rows, and this way
  /// add, star, remove, edit and drag all save with the same method.
  /// A transaction is all-or-nothing: a crash halfway cannot lose courses.
  Future<void> saveCourses(List<Course> courses) async {
    final rows = [
      for (final (i, c) in courses.indexed) {...c.toRow(), 'position': i},
    ];
    await (await database).transaction((txn) async {
      await txn.delete('courses');
      for (final row in rows) {
        await txn.insert('courses', row);
      }
    });
  }
}
