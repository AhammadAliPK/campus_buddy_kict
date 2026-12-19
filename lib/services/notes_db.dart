// Week 11: the SQLite helper. One class owns the database file
// (campus_buddy_kict.db, app-private storage on the device); screens
// only call its methods and never write SQL themselves.
//
// Tables (all version 1, created by onCreate on first launch):
//   notes    — id, title, body, updated_at            (Steps 3-5)
//   profile  — id=1, nickname, bio, matric            (Step 24)
//   courses  — code UNIQUE, name, lecturer, day, time,
//              credit_hours, icon_code_point,
//              is_favorite, enrolled, reminder_on     (homework 1)
//
// IN-CLASS EXERCISE — migrations on paper (adding `pinned`):
// (a) Fresh installs, version 2 CREATE TABLE:
//       CREATE TABLE notes (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         title TEXT NOT NULL,
//         body TEXT NOT NULL,
//         updated_at TEXT NOT NULL,
//         pinned INTEGER NOT NULL DEFAULT 0
//       )
// (b) Existing installs, onUpgrade for version: 2 (keeps every note):
//       onUpgrade: (db, oldVersion, newVersion) async {
//         if (oldVersion < 2) {
//           await db.execute(
//             'ALTER TABLE notes ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0',
//           );
//         }
//       },
// (c) Deleting users' data during an upgrade is unacceptable because
//     an update must never silently destroy information the user
//     created and trusts the app to keep — data loss on upgrade breaks
//     that trust (and, for graded/synced apps, can lose work that
//     cannot be recovered).
import 'dart:io' show Platform;

import 'package:sqflite/sqflite.dart';
// Desktop/Linux + test only (see _ensureDesktopFactory): the native
// sqflite plugin above covers Android/iOS.
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show sqfliteFfiInit, databaseFactoryFfi, databaseFactoryFfiNoIsolate;
import 'package:path/path.dart' as p;

import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/models/note.dart';

class NotesDb {
  // Singleton: one shared instance, private constructor.
  static final NotesDb instance = NotesDb._();
  NotesDb._();

  Database? _db;
  bool _ffiReady = false;

  /// sqflite's native plugin covers Android/iOS. On desktop (Linux
  /// screenshot runs) and in `flutter test` there is no plugin, so we
  /// point sqflite at the FFI factory backed by the system libsqlite3.
  /// Guarded by platform: Android/iOS behaviour is the plain lab code.
  void _ensureDesktopFactory() {
    if (_ffiReady) return;
    _ffiReady = true;
    if (!(Platform.isLinux || Platform.isWindows || Platform.isMacOS)) {
      return;
    }
    sqfliteFfiInit();
    databaseFactory = Platform.environment.containsKey('FLUTTER_TEST')
        ? databaseFactoryFfiNoIsolate
        : databaseFactoryFfi;
  }

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    _ensureDesktopFactory();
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
        // Step 24: the profile survives too — one row, id = 1.
        await db.execute('''
          CREATE TABLE profile (
            id INTEGER PRIMARY KEY,
            nickname TEXT NOT NULL,
            bio TEXT NOT NULL,
            matric TEXT NOT NULL
          )
        ''');
        // Homework 1: courses get their own table (code unique).
        await db.execute('''
          CREATE TABLE courses (
            code TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            lecturer TEXT NOT NULL,
            day TEXT NOT NULL,
            time TEXT NOT NULL,
            credit_hours INTEGER NOT NULL,
            icon_code_point INTEGER NOT NULL,
            is_favorite INTEGER NOT NULL,
            enrolled INTEGER NOT NULL,
            reminder_on INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  // ---- Notes: the four operations (Step 4) ---------------------------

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

  // ---- Notes: search (Step 5) -----------------------------------------
  // LIKE '%q%' = "contains q". The ? placeholders carry the value
  // safely — never build SQL with $q inside the string itself.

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

  /// Homework 3 (optional): raw dump for the hidden /debug/db route.
  Future<List<Map<String, Object?>>> debugAllNotes() async =>
      (await database).rawQuery('SELECT * FROM notes ORDER BY updated_at DESC');

  // ---- Profile (Step 24) -----------------------------------------------

  Future<Map<String, String>?> loadProfile() async {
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

  // ---- Courses (homework 1) ---------------------------------------------

  /// First run (empty table): seed from [seed] (sampleCourses) and
  /// return the seed. Later runs: load what's actually in the DB.
  Future<List<Course>> loadOrSeedCourses(List<Course> seed) async {
    final db = await database;
    final rows = await db.query('courses', orderBy: 'code');
    if (rows.isEmpty) {
      for (final course in seed) {
        await db.insert(
          'courses',
          course.toRow(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      return List.of(seed);
    }
    return rows.map(Course.fromRow).toList();
  }

  /// Add / star / edit / flag changes all funnel through here
  /// (INSERT OR REPLACE on the unique code).
  Future<void> upsertCourse(Course c) async {
    final db = await database;
    await db.insert(
      'courses',
      c.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCourse(String code) async {
    final db = await database;
    await db.delete('courses', where: 'code = ?', whereArgs: [code]);
  }
}
