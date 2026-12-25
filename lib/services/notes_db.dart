// Week 11 Step 3: the whole file is new
import 'package:flutter/material.dart';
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
        // Step 24: one row (id = 1) for the profile
        await db.execute('''
          CREATE TABLE profile (
            id INTEGER PRIMARY KEY,
            nickname TEXT NOT NULL,
            bio TEXT NOT NULL,
            matric TEXT NOT NULL
          )
        ''');
        // Homework 1: the courses, in the order shown on screen
        await db.execute('''
          CREATE TABLE courses (
            code TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            credit_hours INTEGER NOT NULL,
            day TEXT NOT NULL,
            time TEXT NOT NULL,
            venue TEXT NOT NULL,
            icon INTEGER NOT NULL,
            instructor TEXT,
            is_favorite INTEGER NOT NULL DEFAULT 0,
            enrolled INTEGER NOT NULL DEFAULT 0,
            reminder_on INTEGER NOT NULL DEFAULT 0,
            position INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  // ---------- Step 4: notes CRUD ----------

  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());

  // Step 5: search, "contains q" in the title or the body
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

  // ---------- Step 24: the profile (one row, id = 1) ----------

  Future<Map<String, Object?>?> loadProfile() async {
    final rows =
        await (await database).query('profile', where: 'id = 1');
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveProfile(String nickname, String bio, String matric) async =>
      (await database).insert(
        'profile',
        {'id': 1, 'nickname': nickname, 'bio': bio, 'matric': matric},
        conflictAlgorithm: ConflictAlgorithm.replace, // insert or overwrite
      );

  // ---------- Homework 1: courses ----------

  // Icons must be constants (release builds), so store which one by number.
  static const _icons = [
    Icons.code,
    Icons.wifi,
    Icons.phone_iphone,
    Icons.science,
    Icons.auto_stories,
  ];

  Map<String, Object?> _courseToRow(Course c, int position) => {
        'code': c.code,
        'name': c.name,
        'credit_hours': c.creditHours,
        'day': c.day,
        'time': c.time,
        'venue': c.venue,
        'icon': _icons.contains(c.icon) ? _icons.indexOf(c.icon) : 4,
        'instructor': c.instructor,
        'is_favorite': c.isFavorite ? 1 : 0, // SQLite has no bool: 1 / 0
        'enrolled': c.enrolled ? 1 : 0,
        'reminder_on': c.reminderOn ? 1 : 0,
        'position': position,
      };

  Course _courseFromRow(Map<String, Object?> r) => Course(
        r['code'] as String,
        r['name'] as String,
        r['credit_hours'] as int,
        r['day'] as String,
        r['time'] as String,
        r['venue'] as String,
        _icons[r['icon'] as int],
        instructor: r['instructor'] as String?,
        isFavorite: r['is_favorite'] == 1,
        enrolled: r['enrolled'] == 1,
        reminderOn: r['reminder_on'] == 1,
      );

  Future<List<Course>> loadCourses() async {
    final rows =
        await (await database).query('courses', orderBy: 'position');
    return rows.map(_courseFromRow).toList();
  }

  /// Writes the whole list (add, star, remove, edit, reorder = one call).
  Future<void> saveCourses(List<Course> courses) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('courses');
      for (var i = 0; i < courses.length; i++) {
        await txn.insert('courses', _courseToRow(courses[i], i),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
