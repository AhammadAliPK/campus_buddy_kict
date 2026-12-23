import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/data/courses.dart';

class NotesDb {
  // Singleton: one shared instance, private constructor.
  static final NotesDb instance = NotesDb._();
  NotesDb._();

  Database? _db;
  Future<Database> get database async => _db ??= await _open();
    static const _createCourses = '''
    CREATE TABLE courses (
      code TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      creditHours INTEGER NOT NULL,
      day TEXT NOT NULL,
      time TEXT NOT NULL,
      venue TEXT NOT NULL,
      instructor TEXT,
      isFavorite INTEGER NOT NULL,
      enrolled INTEGER NOT NULL,
      reminderOn INTEGER NOT NULL
    )
  ''';

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath();   // app-private folder
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 2,                                // ← CHANGED: Week 11 HW
      onUpgrade: (db, oldVersion, newVersion) async {
        // the app was already installed: add the new table, keep the notes
        if (oldVersion < 2) await db.execute(_createCourses);
      },
      onCreate: (db, version) async {
        // Runs once, ever: first launch, no file yet.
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
        await db.execute(_createCourses);        // ← NEW: Week 11 HW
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
    final rows = await db.query('notes',
        where: 'title LIKE ? OR body LIKE ?',
        whereArgs: ['%$q%', '%$q%'],
        orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<void> update(Note n) async =>
      (await database).update('notes', n.toRow(),
          where: 'id = ?', whereArgs: [n.id]);

  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);

  // Profile: one row only, always id = 1
  Future<Map<String, dynamic>?> loadProfile() async {
    final rows = await (await database).query('profile', where: 'id = 1');
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveProfile(String nickname, String bio, String matric) async =>
      (await database).insert(
        'profile',
        {'id': 1, 'nickname': nickname, 'bio': bio, 'matric': matric},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
  
  // Week 11 HW: courses
  Future<List<Course>> loadCourses() async {
    final rows = await (await database).query('courses');
    if (rows.isEmpty) {                          // first run: start with the samples
      await saveCourses(sampleCourses);
      return List.of(sampleCourses);
    }
    return rows.map((r) => Course.fromRow(r, _iconFor(r['code'] as String))).toList();
  }

  // An icon can't be stored in SQLite, so look it up by course code.
  IconData _iconFor(String code) {
    for (final c in sampleCourses) {
      if (c.code == code) return c.icon;
    }
    return Icons.auto_stories;                   // courses added with the popup
  }

  // Replace the whole table with the current list, all or nothing.
  Future<void> saveCourses(List<Course> courses) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('courses');
      for (final c in courses) {
        await txn.insert('courses', c.toRow());
      }
    });
  }
}