import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/models/note.dart';

class NotesDb {
  static final NotesDb instance = NotesDb._();
  NotesDb._();

  Future<Database>? _db;
  Future<Database> get database => _db ??= _open();

  static const _createCourses = '''
    CREATE TABLE courses (
      code TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      credit_hours INTEGER NOT NULL,
      day TEXT NOT NULL,
      icon TEXT NOT NULL,
      time TEXT NOT NULL,
      venue TEXT NOT NULL,
      instructor TEXT,
      is_favorite INTEGER NOT NULL DEFAULT 0,
      enrolled INTEGER NOT NULL DEFAULT 0,
      reminder_on INTEGER NOT NULL DEFAULT 0
    )
  ''';

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath();
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await db.execute(_createCourses);
      },
      onCreate: (db, version) async {
        await db.execute(_createCourses);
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
    final rows = await db.query(
      'notes',
      where: 'title LIKE ? OR body LIKE ?',
      whereArgs: ['%$q%', '%$q%'],
      orderBy: 'updated_at DESC',
    );
    return rows.map(Note.fromRow).toList();
  }

  Future<void> update(Note n) async => (await database).update(
    'notes',
    n.toRow(),
    where: 'id = ?',
    whereArgs: [n.id],
  );

  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);

  Future<List<Course>> loadCourses(List<Course> seed) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM courses'),
    );
    if (count == 0) {
      final batch = db.batch();
      for (final c in seed) {
        batch.insert('courses', c.toRow());
      }
      await batch.commit(noResult: true);
    }
    final rows = await db.query('courses', orderBy: 'rowid');
    return rows.map(Course.fromRow).toList();
  }

  Future<void> saveCourse(Course c) async {
    final db = await database;
    final changed = await db.update(
      'courses',
      c.toRow(),
      where: 'code = ?',
      whereArgs: [c.code],
    );
    if (changed == 0) await db.insert('courses', c.toRow());
  }

  Future<void> deleteCourse(String code) async =>
      (await database).delete('courses', where: 'code = ?', whereArgs: [code]);

  static const tables = ['notes', 'courses', 'profile'];

  Future<List<Map<String, Object?>>> rawRows(String table) async {
    if (!tables.contains(table)) throw ArgumentError('Unknown table $table');
    return (await database).rawQuery('SELECT * FROM $table');
  }

  Future<Map<String, Object?>?> loadProfile() async {
    final rows = await (await database).query(
      'profile',
      where: 'id = ?',
      whereArgs: [1],
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveProfile(String nickname, String bio, String matric) async =>
      (await database).insert('profile', {
        'id': 1,
        'nickname': nickname,
        'bio': bio,
        'matric': matric,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
}
