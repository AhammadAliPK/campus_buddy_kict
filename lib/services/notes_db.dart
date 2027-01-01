import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/data/courses.dart';

class NotesDb {
  static final NotesDb instance = NotesDb._();

  NotesDb._();

  Database? _db;

  Future<Database> get database async {
    return _db ??= await _open();
  }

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

        await _createProfileTable(db);
        await _createCoursesTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createProfileTable(db);
        }

        if (oldVersion < 3) {
          await _createCoursesTable(db);
        }
      },
    );
  }

  Future<void> _createProfileTable(Database db) async {
  await db.execute('''
    CREATE TABLE profile (
      id INTEGER PRIMARY KEY,
      nickname TEXT NOT NULL,
      bio TEXT NOT NULL,
      matric TEXT NOT NULL
    )
  ''');
}

  Future<Map<String, dynamic>?> loadProfile() async {
    final db = await database;

    final rows = await db.query(
      'profile',
      where: 'id = ?',
      whereArgs: [1],
    );

    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveProfile(
    String nickname,
    String bio,
    String matric,
  ) async {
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

  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query(
      'notes',
      orderBy: 'updated_at DESC',
    );

    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note n) async {
    final db = await database;
    return db.insert('notes', n.toRow());
  }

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

  Future<void> update(Note n) async {
    final db = await database;

    await db.update(
      'notes',
      n.toRow(),
      where: 'id = ?',
      whereArgs: [n.id],
    );
  }

  Future<void> delete(int id) async {
    final db = await database;

    await db.delete(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> _createCoursesTable(Database db) async {
  await db.execute('''
    CREATE TABLE courses (
      code TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      day TEXT NOT NULL,
      time TEXT NOT NULL,
      creditHours INTEGER NOT NULL,
      isFavorite INTEGER NOT NULL DEFAULT 0,
      enrolled INTEGER NOT NULL DEFAULT 0,
      reminderOn INTEGER NOT NULL DEFAULT 0
    )
  ''');
}

Future<List<Course>> loadCourses() async {
  final db = await database;
  final rows = await db.query('courses', orderBy: 'rowid');

  if (rows.isEmpty) {
    await saveCourses(sampleCourses);
    return List.of(sampleCourses);
  }

  return rows.map((row) {
    final code = row['code'] as String;

    return Course(
      code,
      row['name'] as String,
      row['creditHours'] as int,
      row['day'] as String,
      code == 'CSCI 4311' ? Icons.phone_iphone : Icons.code,
      time: row['time'] as String,
      isFavorite: row['isFavorite'] == 1,
      enrolled: row['enrolled'] == 1,
      reminderOn: row['reminderOn'] == 1,
    );
  }).toList();
}

  Future<void> saveCourses(List<Course> courses) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete('courses');

      for (final course in courses) {
        await txn.insert('courses', {
          'code': course.code,
          'name': course.name,
          'day': course.day,
          'time': course.time,
          'creditHours': course.creditHours,
          'isFavorite': course.isFavorite ? 1 : 0,
          'enrolled': course.enrolled ? 1 : 0,
          'reminderOn': course.reminderOn ? 1 : 0,
        });
      }
    });
  }
}