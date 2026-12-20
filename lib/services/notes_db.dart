import 'package:campus_buddy_kict/models/course.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';
import 'package:flutter/foundation.dart';

class NotesDb {
  // Singleton: one shared instance, private constructor
  static final NotesDb instance = NotesDb._();

  NotesDb._();

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath();

    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 3,
      onCreate: (db, version) async {
        // notes table
        await db.execute('''
        CREATE TABLE notes(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          body TEXT NOT NULL,
          updated_at TEXT NOT NULL, 
          pinned INTEGER NOT NULL DEFAULT 0
        )
      ''');

        // profile table
        await db.execute('''
        CREATE TABLE profile(
          id INTEGER PRIMARY KEY,
          nickname TEXT NOT NULL,
          bio TEXT NOT NULL,
          matric TEXT NOT NULL
        )
      ''');

        // courses table
        await _createCoursesTable(db);
      },

      onUpgrade: (db, oldVersion, newVersion) async {
        // Version2: Add pinned column to Notes
        if (oldVersion < 2) {
          await db.execute('''
            ALTER TABLE notes
            ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0
        ''');

          await db.execute('''
            CREATE TABLE profile(
              id INTEGER PRIMARY KEY,
              nickname TEXT NOT NULL,
              bio TEXT NOT NULL,
              matric TEXT NOT NULL
              )
        ''');
        }

        // Version 3: add course table
        if (oldVersion < 3) {
          await _createCoursesTable(db);
        }
      },
    );
  }

  // Create courses table
  Future<void> _createCoursesTable(Database db) async {
    await db.execute('''
      CREATE TABLE courses (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        creditHours INTEGER NOT NULL,
        day TEXT NOT NULL,
        icon INTEGER NOT NULL,
        isFavourite INTEGER NOT NULL DEFAULT 0,
        enrolled INTEGER NOT NULL DEFAULT 0,
        time TEXT NOT NULL DEFAULT '',
        reminderOn INTEGER NOT NULL DEFAULT 0
      )
    ''');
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

  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);

  Future<Map<String, Object?>?> getProfile() async {
    final db = await database;

    final rows = await db.query('profile', where: 'id = ?', whereArgs: [1]);

    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveProfile({
    required String nickname,
    required String bio,
    required String matric,
  }) async {
    final db = await database;

    await db.insert('profile', {
      'id': 1,
      'nickname': nickname,
      'bio': bio,
      'matric': matric,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Course>> listCourses() async {
    final db = await database;

    final rows = await db.query('courses', orderBy: 'code ASC');

    return rows.map(Course.fromRow).toList();
  }

  Future<int> insertCourse(Course course) async {
    final db = await database;

    return db.insert(
      'courses',
      course.toRow(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<int> updateCourse(Course course) async {
    final db = await database;

    return db.update(
      'courses',
      course.toRow(),
      where: 'code = ?',
      whereArgs: [course.code],
    );
  }

  Future<int> deleteCourse(String code) async {
    final db = await database;

    return db.delete('courses', where: 'code = ?', whereArgs: [code]);
  }

  Future<bool> isCourseEmpty() async {
    final db = await database;

    final result = await db.rawQuery('SELECT COUNT(*) AS total FROM courses');

    return (result.first['total'] as int) == 0;
  }

  // Debug: Display all saved courses
  Future<void> debugCourses() async {
    final db = await database;

    final rows = await db.rawQuery('SELECT * FROM courses');

    debugPrint('COURSES DATABASE:');

    for (final row in rows) {
      debugPrint(row.toString());
    }
  }

  // Debug: Display all saved notes
  Future<void> debugNotes() async {
    final db = await database;

    final rows = await db.rawQuery('SELECT * FROM notes');

    debugPrint('NOTES DATABASE:');

    for (final row in rows) {
      debugPrint(row.toString());
    }
  }
}
