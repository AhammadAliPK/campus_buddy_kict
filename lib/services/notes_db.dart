import 'package:flutter/material.dart' show Icons;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../data/courses.dart';
import '../models/course.dart';
import '../models/note.dart';

class NotesDb {
  // Singleton database instance.
  NotesDb._();

  static final instance = NotesDb._();

  Future<Database>? _opening;

  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    try {
      final folder = await getDatabasesPath();

      return await openDatabase(
        p.join(folder, 'campus_buddy_kict.db'),

        // Week 11 exercise: database version 2.
        version: 2,

        // Create the database for a fresh installation.
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE notes (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              body TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              pinned INTEGER NOT NULL DEFAULT 0
            )
          ''');

          await _otherTables(db);
        },

        // Upgrade an existing database without losing notes.
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute(
              'ALTER TABLE notes ADD COLUMN '
              'pinned INTEGER NOT NULL DEFAULT 0',
            );

            await _otherTables(db);
          }
        },
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  // Create profile and courses tables.
  Future<void> _otherTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        nickname TEXT NOT NULL,
        bio TEXT NOT NULL,
        matric TEXT NOT NULL
      )
    ''');

    // Assignment 8: persistent courses.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS courses (
        code TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL,
        day TEXT NOT NULL,
        time TEXT NOT NULL,
        creditHours INTEGER NOT NULL,
        venue TEXT NOT NULL,
        instructor TEXT,
        icon INTEGER NOT NULL,
        position INTEGER NOT NULL,
        isFavorite INTEGER NOT NULL,
        enrolled INTEGER NOT NULL,
        reminderOn INTEGER NOT NULL
      )
    ''');

    // Seed sample courses during initial setup.
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM courses',
      ),
    );

    if (count == 0) {
      for (var i = 0; i < sampleCourses.length; i++) {
        await db.insert(
          'courses',
          _row(sampleCourses[i], i),
        );
      }
    }
  }

  // ============================
  // NOTES
  // ============================

  // Retrieve all notes.
  Future<List<Note>> listAll() {
    return search('');
  }

  // Search notes by title or body.
  Future<List<Note>> search(String query) async {
    final q = query.trim();

    final db = await database;

    final rows = await db.query(
      'notes',

      where: q.isEmpty
          ? null
          : 'title LIKE ? OR body LIKE ?',

      whereArgs: q.isEmpty
          ? null
          : ['%$q%', '%$q%'],

      orderBy: 'pinned DESC, updated_at DESC, id DESC',
    );

    return rows.map(Note.fromRow).toList();
  }

  // Insert a new note.
  Future<int> insert(Note n) async {
    final db = await database;

    return db.insert(
      'notes',
      n.toRow(),
    );
  }

  // Update an existing note.
  Future<void> update(Note n) async {
    final db = await database;

    await db.update(
      'notes',
      n.toRow(),
      where: 'id = ?',
      whereArgs: [n.id!],
    );
  }

  // Delete a note.
  Future<void> delete(int id) async {
    final db = await database;

    await db.delete(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Optional assignment: inspect raw database rows.
  Future<List<Map<String, Object?>>> debugRows() async {
    final db = await database;

    return db.rawQuery(
      'SELECT * FROM notes',
    );
  }

  // ============================
  // PROFILE
  // ============================

  // Retrieve the saved profile.
  Future<Map<String, Object?>?> profile() async {
    final db = await database;

    final rows = await db.query(
      'profile',
      where: 'id = 1',
    );

    return rows.isEmpty ? null : rows.first;
  }

  // Insert or update the single profile row.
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

  // ============================
  // COURSES
  // ============================

  // Convert a Course object into a database row.
  Map<String, Object?> _row(Course c, int i) {
    return {
      'code': c.code,
      'name': c.name,
      'day': c.day,
      'time': c.time,
      'creditHours': c.creditHours,
      'venue': c.venue,
      'instructor': c.instructor,
      'icon': c.icon.codePoint,
      'position': i,
      'isFavorite': c.isFavorite ? 1 : 0,
      'enrolled': c.enrolled ? 1 : 0,
      'reminderOn': c.reminderOn ? 1 : 0,
    };
  }

  // Load courses in their saved display order.
  Future<List<Course>> loadCourses() async {
    final db = await database;

    final rows = await db.query(
      'courses',
      orderBy: 'position',
    );

    final icons = {
      for (final c in sampleCourses)
        c.icon.codePoint: c.icon,
    };

    return rows.map((r) {
      return Course(
        r['code'] as String,
        r['name'] as String,
        r['creditHours'] as int,
        r['day'] as String,

        icons[r['icon']] ?? Icons.auto_stories,

        r['time'] as String,
        r['venue'] as String,
        r['instructor'] as String?,

        isFavorite: r['isFavorite'] == 1,
        enrolled: r['enrolled'] == 1,
        reminderOn: r['reminderOn'] == 1,
      );
    }).toList();
  }

  // Save the complete course list in one transaction.
  Future<void> saveCourses(List<Course> courses) async {
    final db = await database;

    await db.transaction((txn) async {
      final batch = txn.batch();

      batch.delete('courses');

      for (var i = 0; i < courses.length; i++) {
        batch.insert(
          'courses',
          _row(courses[i], i),
        );
      }

      await batch.commit(noResult: true);
    });
  }
}