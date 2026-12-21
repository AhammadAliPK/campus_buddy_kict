import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/models/note.dart';

class NotesDb {
  // Singleton: one shared instance, private constructor.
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
        await db.execute('''
          CREATE TABLE notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS profile (
            id INTEGER PRIMARY KEY,
            nickname TEXT NOT NULL,
            bio TEXT NOT NULL,
            matric TEXT NOT NULL
          )
        ''');

        await _createCoursesTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS profile (
              id INTEGER PRIMARY KEY,
              nickname TEXT NOT NULL,
              bio TEXT NOT NULL,
              matric TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          await _createCoursesTable(db);
        }
      },
    );
  }

  Future<void> _createCoursesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS courses (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        credit_hours INTEGER NOT NULL,
        day TEXT NOT NULL,
        time TEXT NOT NULL,
        venue TEXT NOT NULL,
        instructor TEXT,
        icon_code_point INTEGER NOT NULL,
        enrolled INTEGER NOT NULL DEFAULT 0,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        reminder_on INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  // ---------- Notes CRUD ----------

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

  // Optional debug helper
  Future<List<Map<String, dynamic>>> rawNotes() async {
    final db = await database;
    return db.rawQuery('SELECT * FROM notes');
  }

  // ---------- Profile persistence (single row, id = 1) ----------

  Future<Map<String, dynamic>?> loadProfile() async {
    final db = await database;
    final rows = await db.query(
      'profile',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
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

  // ---------- Courses persistence (Homework 1) ----------

  static IconData _iconFromCodePoint(int codePoint) {
    for (final c in sampleCourses) {
      if (c.icon.codePoint == codePoint) return c.icon;
    }
    const fallbacks = [
      Icons.book,
      Icons.code,
      Icons.phone_android,
      Icons.security,
      Icons.computer,
      Icons.storage,
      Icons.wifi,
      Icons.school,
      Icons.science,
      Icons.calculate,
      Icons.terminal,
      Icons.class_,
      Icons.menu_book,
      Icons.language,
    ];
    for (final icon in fallbacks) {
      if (icon.codePoint == codePoint) return icon;
    }
    return Icons.book;
  }

  Map<String, dynamic> _courseToRow(Course c) => {
        'code': c.code,
        'name': c.name,
        'credit_hours': c.creditHours,
        'day': c.day,
        'time': c.time,
        'venue': c.venue,
        'instructor': c.instructor,
        'icon_code_point': c.icon.codePoint,
        'enrolled': c.enrolled ? 1 : 0,
        'is_favorite': c.isFavorite ? 1 : 0,
        'reminder_on': c.reminderOn ? 1 : 0,
      };

  Course _courseFromRow(Map<String, dynamic> row) => Course(
      row['code'] as String,
      row['name'] as String,
      row['credit_hours'] as int,
      row['day'] as String,
      _iconFromCodePoint(row['icon_code_point'] as int),
      row['time'] as String,
      row['venue'] as String,
      instructor: row['instructor'] as String?,
      enrolled: (row['enrolled'] as int? ?? 0) == 1,
      isFavorite: (row['is_favorite'] as int? ?? 0) == 1,
      reminderOn: (row['reminder_on'] as int? ?? 0) == 1,
    );

  Future<List<Course>> loadOrSeedCourses() async {
    final db = await database;
    final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM courses'),
        ) ??
        0;

    if (count == 0) {
      final batch = db.batch();
      for (final c in sampleCourses) {
        batch.insert(
          'courses',
          _courseToRow(c),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      await batch.commit(noResult: true);
    }

    final rows = await db.query('courses');
    return rows.map(_courseFromRow).toList();
  }

  Future<void> upsertCourse(Course course) async {
    final db = await database;
    await db.insert(
      'courses',
      _courseToRow(course),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCourse(String code) async {
    final db = await database;
    await db.delete(
      'courses',
      where: 'code = ?',
      whereArgs: [code],
    );
  }

  Future<void> clearAllFavorites() async {
    final db = await database;
    await db.update('courses', {'is_favorite': 0});
  }
}