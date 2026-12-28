import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/models/note.dart';

typedef DbRow = Map<String, Object?>;
typedef ProfileRow = Map<String, String>;

class NotesDb {
  static final NotesDb instance = NotesDb._();
  NotesDb._();

  Database? _db;
  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath();
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE profile (
            id INTEGER PRIMARY KEY,
            nickname TEXT NOT NULL,
            bio TEXT NOT NULL,
            matric TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE courses (
            code TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            credit_hours INTEGER NOT NULL,
            day TEXT NOT NULL,
            icon_code INTEGER NOT NULL,
            time TEXT NOT NULL,
            venue TEXT NOT NULL,
            instructor TEXT,
            is_favorite INTEGER NOT NULL DEFAULT 0,
            enrolled INTEGER NOT NULL DEFAULT 0,
            reminder_on INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
    );
  }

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

  Future<void> delete(int id) async => (await database).delete(
    'notes',
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<ProfileRow?> loadProfile() async {
    final db = await database;
    final rows = await db.query('profile', where: 'id = ?', whereArgs: [1]);
    if (rows.isEmpty) return null;
    final row = rows.first;
    return {
      'nickname': row['nickname'] as String,
      'bio': row['bio'] as String,
      'matric': row['matric'] as String,
    };
  }

  Future<void> saveProfile({
    required String nickname,
    required String bio,
    required String matric,
  }) async {
    final db = await database;
    await db.insert(
      'profile',
      {
        'id': 1,
        'nickname': nickname,
        'bio': bio,
        'matric': matric,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Course>> listCourses() async {
    final db = await database;
    final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM courses'),
        ) ??
        0;

    if (count == 0) {
      for (final c in sampleCourses) {
        await db.insert(
          'courses',
          c.toRow(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }

    final rows = await db.query('courses');
    return rows.map(Course.fromRow).toList();
  }

  Future<void> insertCourse(Course c) async => (await database).insert(
    'courses',
    c.toRow(),
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  Future<void> updateCourse(String oldCode, Course updated) async =>
      (await database).update(
        'courses',
        updated.toRow(),
        where: 'code = ?',
        whereArgs: [oldCode],
      );

  Future<void> deleteCourse(String code) async => (await database).delete(
    'courses',
    where: 'code = ?',
    whereArgs: [code],
  );

  Future<List<DbRow>> rawNotes() async =>
      (await database).rawQuery('SELECT * FROM notes');
}