import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:campus_buddy_kict/models/course.dart';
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
            time TEXT NOT NULL,
            venue TEXT NOT NULL,
            icon_code_point INTEGER NOT NULL,
            instructor TEXT,
            is_favorite INTEGER NOT NULL DEFAULT 0,
            enrolled INTEGER NOT NULL DEFAULT 0,
            reminder_on INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
    );
  }

  // ----- Notes -----

  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());

  Future<void> update(Note n) async => (await database).update(
    'notes',
    n.toRow(),
    where: 'id = ?',
    whereArgs: [n.id],
  );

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

  // ----- Profile (single row, id = 1) -----

  Future<Map<String, String>?> getProfile() async {
    final db = await database;
    final rows = await db.query(
      'profile',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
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
    await db.insert('profile', {
      'id': 1,
      'nickname': nickname,
      'bio': bio,
      'matric': matric,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ----- Courses (Assignment 8 homework) -----

  static const List<IconData> _knownCourseIcons = [
    Icons.phone_iphone,
    Icons.code,
    Icons.storage,
    Icons.smart_toy,
    Icons.computer,
    Icons.auto_stories,
    Icons.book,
  ];

  static IconData _iconFromCodePoint(int codePoint) {
    for (final icon in _knownCourseIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    return Icons.book;
  }

  static Map<String, dynamic> _courseToRow(Course c) => {
    'code': c.code,
    'name': c.name,
    'credit_hours': c.creditHours,
    'day': c.day,
    'time': c.time,
    'venue': c.venue,
    'icon_code_point': c.icon.codePoint,
    'instructor': c.instructor,
    'is_favorite': c.isFavorite ? 1 : 0,
    'enrolled': c.enrolled ? 1 : 0,
    'reminder_on': c.reminderOn ? 1 : 0,
  };

  static Course _courseFromRow(Map<String, dynamic> row) => Course(
    row['code'] as String,
    row['name'] as String,
    row['credit_hours'] as int,
    row['day'] as String,
    row['time'] as String,
    row['venue'] as String,
    _iconFromCodePoint(row['icon_code_point'] as int),
    instructor: row['instructor'] as String?,
    isFavorite: (row['is_favorite'] as int) == 1,
    enrolled: (row['enrolled'] as int) == 1,
    reminderOn: (row['reminder_on'] as int) == 1,
  );

  /// Loads the saved courses, or seeds the table from [seed] on first run.
  Future<List<Course>> loadOrSeedCourses(List<Course> seed) async {
    final db = await database;
    final rows = await db.query('courses', orderBy: 'rowid');
    if (rows.isEmpty) {
      final batch = db.batch();
      for (final course in seed) {
        batch.insert(
          'courses',
          _courseToRow(course),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
      return List<Course>.of(seed);
    }
    return rows.map(_courseFromRow).toList();
  }

  Future<void> insertCourse(Course course) async {
    final db = await database;
    await db.insert(
      'courses',
      _courseToRow(course),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Updates [course]; pass [previousCode] when its primary key changed.
  Future<void> updateCourse(Course course, {String? previousCode}) async {
    final db = await database;
    final oldCode = previousCode ?? course.code;

    if (oldCode == course.code) {
      await db.update(
        'courses',
        _courseToRow(course),
        where: 'code = ?',
        whereArgs: [course.code],
      );
    } else {
      await db.transaction((txn) async {
        await txn.delete('courses', where: 'code = ?', whereArgs: [oldCode]);
        await txn.insert(
          'courses',
          _courseToRow(course),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      });
    }
  }

  Future<void> deleteCourse(String code) async {
    final db = await database;
    await db.delete('courses', where: 'code = ?', whereArgs: [code]);
  }

  Future<void> clearAllFavourites() async {
    final db = await database;
    await db.update('courses', {'is_favorite': 0});
  }
}
