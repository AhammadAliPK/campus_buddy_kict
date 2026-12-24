import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/data/courses.dart';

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
            day TEXT NOT NULL,
            time TEXT NOT NULL,
            creditHours INTEGER NOT NULL,
            venue TEXT NOT NULL,
            instructor TEXT NOT NULL,
            icon INTEGER NOT NULL,
            isFavorite INTEGER NOT NULL,
            enrolled INTEGER NOT NULL,
            reminderOn INTEGER NOT NULL
          )
        ''');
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

  Future<Map<String, dynamic>?> loadProfile() async {
    final rows = await (await database)
        .query('profile', where: 'id = ?', whereArgs: [1]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveProfile(String nickname, String bio, String matric) async =>
      (await database).insert(
          'profile',
          {'id': 1, 'nickname': nickname, 'bio': bio, 'matric': matric},
          conflictAlgorithm: ConflictAlgorithm.replace);

  Future<List<Course>> listCourses() async {
    final db = await database;
    var rows = await db.query('courses');
    if (rows.isEmpty) {
      for (final c in sampleCourses) {
        await saveCourse(c);
      }
      rows = await db.query('courses');
    }
    return rows.map(Course.fromRow).toList();
  }

  Future<void> saveCourse(Course c) async => (await database).insert(
      'courses', c.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> deleteCourse(String code) async => (await database)
      .delete('courses', where: 'code = ?', whereArgs: [code]);
}
