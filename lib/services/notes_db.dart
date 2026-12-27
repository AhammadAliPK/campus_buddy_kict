import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/data/courses.dart';

class NotesDb {
  static final NotesDb instance = NotesDb._();

  NotesDb._();

  Future<Database>? _db;

  Future<Database> get database => _db ??= _open();

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath();

    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 2,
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

        await _createAdditionalTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            ALTER TABLE notes
            ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0
          ''');

          await _createAdditionalTables(db);
        }
      },
    );
  }

  Future<void> _createAdditionalTables(Database db) async {
    // Week 11: Profile table
    await db.execute('''
      CREATE TABLE profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        nickname TEXT NOT NULL,
        bio TEXT NOT NULL,
        matric TEXT NOT NULL
      )
    ''');

    // Assignment 8: Courses table
    await db.execute('''
      CREATE TABLE courses (
        code TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL,
        credit_hours INTEGER NOT NULL,
        day TEXT NOT NULL,
        time TEXT NOT NULL,
        venue TEXT NOT NULL,
        instructor TEXT,
        icon_code INTEGER NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        enrolled INTEGER NOT NULL DEFAULT 0,
        reminder_on INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Seed sample courses only when the table is created.
    final batch = db.batch();

    for (int i = 0; i < sampleCourses.length; i++) {
      batch.insert('courses', {...sampleCourses[i].toRow(), 'sort_order': i});
    }

    await batch.commit(noResult: true);
  }

  // =========================
  // NOTES CRUD
  // =========================

  Future<List<Note>> listAll() async {
    final db = await database;

    final rows = await db.query('notes', orderBy: 'updated_at DESC');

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

    await db.update('notes', n.toRow(), where: 'id = ?', whereArgs: [n.id]);
  }

  Future<void> delete(int id) async {
    final db = await database;

    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  // =========================
  // PROFILE PERSISTENCE
  // =========================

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

    await db.insert('profile', {
      'id': 1,
      'nickname': nickname,
      'bio': bio,
      'matric': matric,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // =========================
  // COURSES PERSISTENCE
  // =========================

  Future<List<Course>> loadCourses() async {
    final db = await database;

    final rows = await db.query('courses', orderBy: 'sort_order ASC');

    return rows.map(Course.fromRow).toList();
  }

  Future<void> saveCourses(List<Course> courses) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete('courses');

      final batch = txn.batch();

      for (int i = 0; i < courses.length; i++) {
        batch.insert('courses', {...courses[i].toRow(), 'sort_order': i});
      }

      await batch.commit(noResult: true);
    });
  }

  // Optional debug feature
  Future<List<Map<String, dynamic>>> debugNotes() async {
    final db = await database;
    return db.rawQuery('SELECT * FROM notes');
  }
}
