import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/models/note.dart';

class NotesDb {
  static final NotesDb instance = NotesDb._();

  NotesDb._();

  Database? _db;

  static const _createCourses = '''
    CREATE TABLE courses (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      code TEXT NOT NULL UNIQUE,
      name TEXT NOT NULL,
      day TEXT NOT NULL,
      time TEXT NOT NULL,
      credit_hours INTEGER NOT NULL,
      venue TEXT NOT NULL,
      instructor TEXT,
      icon TEXT NOT NULL,
      is_favorite INTEGER NOT NULL DEFAULT 0,
      enrolled INTEGER NOT NULL DEFAULT 0,
      reminder_on INTEGER NOT NULL DEFAULT 0
    )
  ''';

  Future<Database> get database async => _db ??= await _open();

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

        await db.execute('''
          CREATE TABLE profile (
            id INTEGER PRIMARY KEY,
            nickname TEXT NOT NULL,
            bio TEXT NOT NULL,
            matric TEXT NOT NULL
          )
        ''');

        await db.execute(_createCourses);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // IF NOT EXISTS: some version 1 databases already have this table.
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
          // An earlier draft of the app made a courses table with different
          // columns. Move it aside instead of dropping it.
          final draft = await db.query(
            'sqlite_master',
            where: 'type = ? AND name = ?',
            whereArgs: ['table', 'courses'],
          );
          if (draft.isNotEmpty) {
            await db.execute('ALTER TABLE courses RENAME TO courses_old');
          }

          await db.execute(_createCourses);
        }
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

  Future<void> update(Note n) async => (await database).update(
    'notes',
    n.toRow(),
    where: 'id = ?',
    whereArgs: [n.id],
  );

  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);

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

  Future<List<Course>> listCourses() async {
    final rows = await (await database).query('courses', orderBy: 'id');
    return rows.map(Course.fromRow).toList();
  }

  Future<void> seedCourses(List<Course> courses) async {
    final batch = (await database).batch();

    for (final c in courses) {
      batch.insert('courses', c.toRow());
    }

    await batch.commit(noResult: true);
  }

  Future<void> insertCourse(Course c) async {
    await (await database).insert('courses', c.toRow());
  }

  Future<void> updateCourse(Course c, {String? oldCode}) async {
    await (await database).update(
      'courses',
      c.toRow(),
      where: 'code = ?',
      whereArgs: [oldCode ?? c.code],
    );
  }

  Future<void> clearFavoriteCourses() async {
    await (await database).update('courses', {'is_favorite': 0});
  }

  Future<void> deleteCourse(String code) async {
    await (await database).delete(
      'courses',
      where: 'code = ?',
      whereArgs: [code],
    );
  }

  Future<List<Map<String, Object?>>> debugNotes() async =>
      (await database).rawQuery('SELECT * FROM notes');

  Future<Map<String, Object?>?> getProfile() async {
    final db = await database;

    final rows = await db.query('profile', where: 'id = ?', whereArgs: [1]);

    if (rows.isEmpty) return null;

    return rows.first;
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
}
