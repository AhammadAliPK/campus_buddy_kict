import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/models/note.dart';

/// Week 11: the one class that owns the SQLite database. Screens only call
/// its typed methods — they never see SQL.
class NotesDb {
  // Singleton: one shared instance, private constructor, one open handle.
  static final NotesDb instance = NotesDb._();
  NotesDb._();

  Database? _db;
  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath(); // app-private folder
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      // Version 2 (Week 11 homework) adds the courses table. A phone that
      // already has the version 1 file keeps its notes: onUpgrade only adds.
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createCourses(db);
      },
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
        // Step 24: the profile lives here too — a single row with id = 1.
        await db.execute('''
          CREATE TABLE profile (
            id INTEGER PRIMARY KEY,
            nickname TEXT NOT NULL,
            bio TEXT NOT NULL,
            matric TEXT NOT NULL
          )
        ''');
        await _createCourses(db);
      },
    );
  }

  /// Creates the courses table and fills it with the sample courses. It runs
  /// only when the table is new (empty), so a user who later removes every
  /// course sees the empty state, not the samples coming back.
  static Future<void> _createCourses(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE courses (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        credit_hours REAL NOT NULL,
        day TEXT NOT NULL,
        time TEXT NOT NULL,
        venue TEXT NOT NULL,
        icon TEXT NOT NULL,
        instructor TEXT,
        starred INTEGER NOT NULL DEFAULT 0,
        enrolled INTEGER NOT NULL DEFAULT 0,
        reminder_on INTEGER NOT NULL DEFAULT 0,
        position INTEGER NOT NULL
      )
    ''');
    final batch = db.batch();
    for (var i = 0; i < sampleCourses.length; i++) {
      batch.insert('courses', sampleCourses[i].toRow(i));
    }
    await batch.commit(noResult: true);
  }

  // ---- notes: the four CRUD operations + search ----

  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());

  /// LIKE '%q%' = "contains q". The ? placeholders carry the value safely —
  /// never build SQL with $q inside the string itself.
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

  // ---- profile: one row, id = 1 ----

  /// The saved profile, or null if it was never saved (first run).
  Future<({String nickname, String bio, String matric})?> loadProfile() async {
    final rows = await (await database).query(
      'profile',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return (
      nickname: row['nickname'] as String,
      bio: row['bio'] as String,
      matric: row['matric'] as String,
    );
  }

  /// Insert the row the first time, overwrite it after that.
  Future<void> saveProfile({
    required String nickname,
    required String bio,
    required String matric,
  }) async => (await database).insert('profile', {
    'id': 1,
    'nickname': nickname,
    'bio': bio,
    'matric': matric,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  // ---- courses (Week 11 homework) ----

  Future<List<Course>> listCourses() async {
    final rows = await (await database).query('courses', orderBy: 'position');
    return rows.map(Course.fromRow).toList();
  }

  /// Insert a new course, or put a removed one back (UNDO).
  Future<void> insertCourse(Course c, int position) async =>
      (await database).insert(
        'courses',
        c.toRow(position),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  /// Star, enrol, bell or edit: the row keeps its position.
  Future<void> updateCourse(Course c) async {
    final row = c.toRow(0)..remove('position');
    await (await database).update(
      'courses',
      row,
      where: 'code = ?',
      whereArgs: [c.code],
    );
  }

  Future<void> deleteCourse(String code) async =>
      (await database).delete('courses', where: 'code = ?', whereArgs: [code]);

  /// After a drag-to-reorder (or UNDO), save every course's new position.
  Future<void> saveCourseOrder(List<Course> courses) async {
    final batch = (await database).batch();
    for (var i = 0; i < courses.length; i++) {
      batch.update(
        'courses',
        {'position': i},
        where: 'code = ?',
        whereArgs: [courses[i].code],
      );
    }
    await batch.commit(noResult: true);
  }

  // ---- debug (homework 3) ----

  Future<List<Map<String, Object?>>> rawNotes() async =>
      (await database).rawQuery('SELECT * FROM notes');
}
