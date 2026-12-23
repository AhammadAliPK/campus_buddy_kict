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

  static const _createProfileTable = '''
    CREATE TABLE IF NOT EXISTS profile (
      id INTEGER PRIMARY KEY,
      nickname TEXT NOT NULL,
      bio TEXT NOT NULL,
      matric TEXT NOT NULL
    )
  ''';

  static const _createCoursesTable = '''
    CREATE TABLE IF NOT EXISTS courses (
      code TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      day TEXT NOT NULL,
      time TEXT NOT NULL,
      credit_hours INTEGER NOT NULL,
      icon_code INTEGER NOT NULL,
      is_favorite INTEGER NOT NULL DEFAULT 0,
      enrolled INTEGER NOT NULL DEFAULT 0,
      reminder_on INTEGER NOT NULL DEFAULT 0,
      venue TEXT NOT NULL DEFAULT '',
      instructor TEXT
    )
  ''';

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath(); // app-private folder
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 4,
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
        await db.execute(_createProfileTable);
        await db.execute(_createCoursesTable);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(_createProfileTable);
        }
        if (oldVersion < 4) {
        await db.execute(_createCoursesTable);
        }
      },
    );
  }

  Future<List<Note>> listAll() async { // <- ADD
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());
  
  Future<List<Note>> search(String q) async { // <- ADD
    final db = await database;
    final rows = await db.query('notes',
        where: 'title LIKE ? OR body LIKE ?',
        whereArgs: ['%$q%', '%$q%'],
        orderBy: 'updated_at DESC'
    );
    return rows.map(Note.fromRow).toList();
  }   

  Future<void> update(Note n) async =>
      (await database).update('notes', n.toRow(),
          where: 'id = ?', whereArgs: [n.id]);

  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);

  Future loadProfile() async {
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

  Future<List<Course>> loadCourses(List<Course> seed) async {
  final db = await database;
  final count = Sqflite.firstIntValue(
    await db.rawQuery('SELECT COUNT(*) FROM courses'),
  );
  if (count == 0) {
    for (final c in seed) {
      await db.insert(
        'courses',
        c.toRow(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }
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
}