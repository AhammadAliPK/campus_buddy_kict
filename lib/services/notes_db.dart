
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/models/course.dart';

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
        // Notes table
        await db.execute('''
          CREATE TABLE notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        // Step 24: Profile table
        await _createProfileTable(db);

        // Week 11 Homework 1: Courses table
        await _createCoursesTable(db);
      },

      // Upgrade database without losing existing data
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

  // Step 24: Create profile table
  Future<void> _createProfileTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS profile (
        id INTEGER PRIMARY KEY,
        nickname TEXT NOT NULL,
        bio TEXT NOT NULL,
        matric TEXT NOT NULL
      )
    ''');
  }

  // Week 11 Homework 1: Create courses table
  Future<void> _createCoursesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS courses (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        creditHours INTEGER NOT NULL,
        day TEXT NOT NULL,
        icon INTEGER NOT NULL,
        time TEXT NOT NULL DEFAULT '',
        isFavorite INTEGER NOT NULL DEFAULT 0,
        enrolled INTEGER NOT NULL DEFAULT 0,
        reminderOn INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Track whether sample courses have been inserted
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  // Notes: Read all
  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  // Notes: Insert
  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());

  // Notes: Search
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

  // Notes: Update
  Future<void> update(Note n) async =>
      (await database).update(
        'notes',
        n.toRow(),
        where: 'id = ?',
        whereArgs: [n.id],
      );

  // Notes: Delete
  Future<void> delete(int id) async =>
      (await database).delete(
        'notes',
        where: 'id = ?',
        whereArgs: [id],
      );

  // Step 24: Load profile
  Future<Map<String, dynamic>?> loadProfile() async {
    final db = await database;

    final rows = await db.query(
      'profile',
      where: 'id = ?',
      whereArgs: [1],
    );

    return rows.isEmpty ? null : rows.first;
  }

  // Step 24: Save profile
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

  // Week 11 Homework 1: Load courses
  Future<List<Course>> loadCourses() async {
    final db = await database;
    final rows = await db.query('courses');

    return rows.map(Course.fromRow).toList();
  }

  // Week 11 Homework 1: Seed sample courses on first run
  Future<void> seedCourses(List<Course> samples) async {
    final db = await database;

    await db.transaction((txn) async {
      final settings = await txn.query(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['courses_seeded'],
      );

      if (settings.isNotEmpty) return;

      final rows = await txn.query('courses', limit: 1);

      if (rows.isEmpty) {
        for (final course in samples) {
          await txn.insert('courses', course.toRow());
        }
      }

      await txn.insert(
        'app_settings',
        {
          'key': 'courses_seeded',
          'value': 'true',
        },
      );
    });
  }

  // Week 11 Homework 1: Add course
  Future<void> insertCourse(Course course) async {
    final db = await database;
    await db.insert('courses', course.toRow());
  }

  // Week 11 Homework 1: Update course
  Future<void> updateCourse(Course course) async {
    final db = await database;

    await db.update(
      'courses',
      course.toRow(),
      where: 'code = ?',
      whereArgs: [course.code],
    );
  }

  // Week 11 Homework 1: Delete course
  Future<void> deleteCourse(String code) async {
    final db = await database;

    await db.delete(
      'courses',
      where: 'code = ?',
      whereArgs: [code],
    );
  }
}
