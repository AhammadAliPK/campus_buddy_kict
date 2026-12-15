import 'dart:async';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/models/note.dart';

class AppDb {
  static final AppDb instance = AppDb._();
  AppDb._();

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath();
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 3,
      onCreate: (db, version) async => _createTables(db),
      onUpgrade: (db, oldVersion, newVersion) async {
        await db.execute('DROP TABLE IF EXISTS notes');
        await db.execute('DROP TABLE IF EXISTS courses');
        await db.execute('DROP TABLE IF EXISTS profile');
        await _createTables(db);
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE courses (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        credit_hours INTEGER NOT NULL,
        day TEXT NOT NULL,
        icon_code INTEGER NOT NULL,
        enrolled INTEGER NOT NULL,
        time TEXT NOT NULL,
        reminder_on INTEGER NOT NULL,
        starred INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        nickname TEXT NOT NULL,
        bio TEXT NOT NULL,
        matric TEXT NOT NULL,
        photo_path TEXT,
        ring_index INTEGER NOT NULL
      )
    ''');

    for (final c in sampleCourses) {
      await db.insert(
        'courses',
        c.toRow(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    await db.insert('profile', {
      'id': 1,
      'nickname': 'Guest Student',
      'bio': 'Kuliyyah of ICT  Year 2  Loves nasi ayam and clean code.',
      'matric': '',
      'photo_path': null,
      'ring_index': 0,
    });
  }

  // --- Notes ---
  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<List<Note>> search(String query) async {
    final db = await database;
    final rows = await db.query(
      'notes',
      where: 'title LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'updated_at DESC',
    );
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

  Future<void> delete(int id) async => (await database).delete(
        'notes',
        where: 'id = ?',
        whereArgs: [id],
      );

  // --- Courses ---
  Future<List<Course>> listCourses() async {
    final db = await database;
    final rows = await db.query('courses', orderBy: 'code ASC');
    return rows.map(Course.fromRow).toList();
  }

  Future<void> insertCourse(Course c) async => (await database).insert(
        'courses',
        c.toRow(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<void> updateCourse(Course c) async => (await database).update(
        'courses',
        c.toRow(),
        where: 'code = ?',
        whereArgs: [c.code],
      );

  Future<void> deleteCourse(String code) async => (await database).delete(
        'courses',
        where: 'code = ?',
        whereArgs: [code],
      );

  Future<void> clearCourses() async => (await database).delete('courses');

  // --- Profile (Single Row) ---
  Future<Map<String, dynamic>> getProfile() async {
    final db = await database;
    final rows = await db.query('profile', where: 'id = 1', limit: 1);
    if (rows.isNotEmpty) return rows.first;
    return {
      'id': 1,
      'nickname': 'Guest Student',
      'bio': 'Kuliyyah of ICT  Year 2  Loves nasi ayam and clean code.',
      'matric': '',
      'photo_path': null,
      'ring_index': 0,
    };
  }

  Future<void> saveProfile({
    required String nickname,
    required String bio,
    required String matric,
    required String? photoPath,
    required int ringIndex,
  }) async {
    final db = await database;
    await db.insert(
      'profile',
      {
        'id': 1,
        'nickname': nickname,
        'bio': bio,
        'matric': matric,
        'photo_path': photoPath,
        'ring_index': ringIndex,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}