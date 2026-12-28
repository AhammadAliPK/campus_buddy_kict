// <- ADD — the whole file is new
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/models/course.dart';

class NotesDb {
  // Singleton: one shared instance, private constructor.
  static final NotesDb instance = NotesDb._();
  NotesDb._();
  Future<Database>? _db;

  Future<Database> get database => _db ??= _open();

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

  Future<void> _createCoursesTable(Database db) async {
    await db.execute('''
    CREATE TABLE IF NOT EXISTS courses (
      code TEXT PRIMARY KEY NOT NULL,
      name TEXT NOT NULL,
      credit_hours INTEGER NOT NULL,
      day TEXT NOT NULL,
      icon INTEGER NOT NULL,
      time TEXT NOT NULL,
      venue TEXT NOT NULL,
      instructor TEXT,
      is_favorite INTEGER NOT NULL DEFAULT 0,
      enrolled INTEGER NOT NULL DEFAULT 0,
      reminder_on INTEGER NOT NULL DEFAULT 0
    )
  ''');
  }

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath(); // app-private folder
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 3,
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
        await _createProfileTable(db);
        await _createCoursesTable(db);
      },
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

  Future<Map<String, dynamic>?> loadProfile() async {
    final db = await database;
    final rows = await db.query('profile', where: 'id = ?', whereArgs: [1]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveProfile(String nickname, String bio, String matric) async {
    final db = await database;
    await db.insert('profile', {
      'id': 1,
      'nickname': nickname,
      'bio': bio,
      'matric': matric,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Course>> listCourses() async {
    final db = await database;
    final rows = await db.query('courses');
    return rows.map(Course.fromRow).toList();
  }

  Future<void> insertCourse(Course course) async {
    final db = await database;
    await db.insert('courses', course.toRow());
  }

  Future<void> updateCourse(Course course, {String? oldCode}) async {
    final db = await database;
    await db.update(
      'courses',
      course.toRow(),
      where: 'code = ?',
      whereArgs: [oldCode ?? course.code],
    );
  }

  Future<void> deleteCourse(String code) async {
    final db = await database;
    await db.delete('courses', where: 'code = ?', whereArgs: [code]);
  }

  Future<List<Map<String, dynamic>>> debugNotes() async {
    final db = await database;
    return db.rawQuery('SELECT * FROM notes');
  }
}
