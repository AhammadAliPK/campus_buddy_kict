import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/models/note.dart';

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
      updated_at TEXT NOT NULL,
      pinned INTEGER NOT NULL DEFAULT 0
    )''';
  static const _createProfile = '''
    CREATE TABLE profile (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      nickname TEXT NOT NULL,
      bio TEXT NOT NULL,
      matric TEXT NOT NULL
    )''';
  static const _createCourses = '''
    CREATE TABLE courses (
      code TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      credit_hours INTEGER NOT NULL,
      days TEXT NOT NULL,
      time TEXT NOT NULL,
      venue TEXT NOT NULL,
      icon INTEGER NOT NULL,
      instructor TEXT,
      is_favourite INTEGER NOT NULL DEFAULT 0,
      enrolled INTEGER NOT NULL DEFAULT 0,
      start_time TEXT NOT NULL DEFAULT '',
      reminder_on INTEGER NOT NULL DEFAULT 0
    )''';

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath(); // app-private folder
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 2,
      // Fresh install: no file yet, build the latest schema directly.
      onCreate: (db, version) async {
        await db.execute(_createNotes);
        await db.execute(_createProfile);
        await db.execute(_createCourses);
      },
      // Existing install: evolve the old file in place, keeping every row.
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
              'ALTER TABLE notes ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0');
          await db.execute(_createProfile);
          await db.execute(_createCourses);
        }
      },
    );
  }

  // ---- notes ----
  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());
  Future<void> update(Note n) async => (await database)
      .update('notes', n.toRow(), where: 'id = ?', whereArgs: [n.id]);
  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);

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

  // ---- profile (single row, id = 1) ----
  Future<Map<String, Object?>?> getProfile() async {
    final rows = await (await database).query('profile', where: 'id = 1');
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveProfile(String nickname, String bio, String matric) async =>
      (await database).insert(
        'profile',
        {'id': 1, 'nickname': nickname, 'bio': bio, 'matric': matric},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  // ---- courses ----
  Future<List<Course>> listCourses() async {
    final rows = await (await database).query('courses', orderBy: 'rowid');
    return rows.map(Course.fromRow).toList();
  }

  Future<void> insertCourse(Course c) async => (await database).insert(
      'courses', c.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> updateCourse(Course c) async => (await database).update(
      'courses', c.toRow(), where: 'code = ?', whereArgs: [c.code]);
  Future<void> deleteCourse(String code) async => (await database)
      .delete('courses', where: 'code = ?', whereArgs: [code]);
}
