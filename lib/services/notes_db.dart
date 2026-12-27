
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/models/course.dart';

class NotesDb {
  // Singleton: one shared instance, private constructor.
  static final NotesDb instance = NotesDb._();
  NotesDb._();

  Database? _db;

  Future<Database> get database async =>
      _db ??= await _open();

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath();

    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 4,

      // CREATE TABLES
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
    creditHours INTEGER NOT NULL,
    day TEXT NOT NULL,
    icon INTEGER NOT NULL,
    time TEXT NOT NULL,
    venue TEXT NOT NULL,
    instructor TEXT,
    isFavorite INTEGER NOT NULL DEFAULT 0,
    enrolled INTEGER NOT NULL DEFAULT 0,
    reminderOn INTEGER NOT NULL DEFAULT 0
  )
''');
      },

      // DATABASE MIGRATION
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS profile (
              id INTEGER PRIMARY KEY,
              nickname TEXT NOT NULL,
              bio TEXT NOT NULL,
              matric TEXT NOT NULL
            )
          ''');
        }

        if (oldVersion < 3) {
          final columns = await db.rawQuery(
            'PRAGMA table_info(notes)',
          );

          final pinnedExists = columns.any(
                (column) => column['name'] == 'pinned',
          );

          if (!pinnedExists) {
            await db.execute('''
      ALTER TABLE notes
      ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0
    ''');
          }
        }

        if (oldVersion < 4) {
          await db.execute('''
    CREATE TABLE IF NOT EXISTS courses (
      code TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      creditHours INTEGER NOT NULL,
      day TEXT NOT NULL,
      icon INTEGER NOT NULL,
      time TEXT NOT NULL,
      venue TEXT NOT NULL,
      instructor TEXT,
      isFavorite INTEGER NOT NULL DEFAULT 0,
      enrolled INTEGER NOT NULL DEFAULT 0,
      reminderOn INTEGER NOT NULL DEFAULT 0
    )
  ''');
        }
      },
    );
  }

  // READ ALL NOTES
  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query(
      'notes',
      orderBy: 'updated_at DESC',
    );

    return rows.map(Note.fromRow).toList();
  }

  // CREATE NOTE
  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());

  // SEARCH NOTES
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

  // UPDATE NOTE
  Future<void> update(Note n) async =>
      (await database).update(
        'notes',
        n.toRow(),
        where: 'id = ?',
        whereArgs: [n.id],
      );

  // DELETE NOTE
  Future<void> delete(int id) async =>
      (await database).delete(
        'notes',
        where: 'id = ?',
        whereArgs: [id],
      );

  // PROFILE: READ
  Future<Map<String, dynamic>?> getProfile() async {
    final db = await database;

    final rows = await db.query(
      'profile',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    print('PROFILE DATA FROM SQLITE: $rows');

    if (rows.isEmpty) return null;

    return rows.first;
  }

  // PROFILE: CREATE OR UPDATE
  Future<void> saveProfile({
    required String nickname,
    required String bio,
    required String matric,
  }) async {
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

    print('PROFILE SAVED: ${await getProfile()}');
  }

  // COURSES: READ ALL
  Future<List<Course>> getCourses() async {
    final db = await database;

    final rows = await db.query(
      'courses',
      orderBy: 'code ASC',
    );

    return rows.map(Course.fromRow).toList();
  }

  // COURSES: INSERT
  Future<void> insertCourse(Course course) async {
    final db = await database;

    await db.insert(
      'courses',
      course.toRow(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // COURSES: UPDATE
  Future<void> updateCourse(Course course) async {
    final db = await database;

    await db.update(
      'courses',
      course.toRow(),
      where: 'code = ?',
      whereArgs: [course.code],
    );
  }

  // COURSES: DELETE
  Future<void> deleteCourse(String code) async {
    final db = await database;

    await db.delete(
      'courses',
      where: 'code = ?',
      whereArgs: [code],
    );
  }

  // COURSES: SEED INITIAL DATA
  Future<void> seedCourses(List<Course> courses) async {
    final db = await database;

    final existingCourses = await db.query(
      'courses',
      limit: 1,
    );

    if (existingCourses.isNotEmpty) return;

    final batch = db.batch();

    for (final course in courses) {
      batch.insert('courses', course.toRow());
    }

    await batch.commit(noResult: true);
  }
}
