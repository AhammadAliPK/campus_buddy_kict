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
    final dbFolder = await getDatabasesPath(); // app-private folder
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 2, // v2 = Homework 1: courses table
      onUpgrade: (db, oldVersion, newVersion) async {
        // existing installs (v1) get the new table, notes are kept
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
        // Step 24: one-row profile table (id is always 1)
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

  static Future<void> _createCourses(Database db) => db.execute('''
        CREATE TABLE courses (
          code TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          credit_hours INTEGER NOT NULL,
          day TEXT NOT NULL,
          icon INTEGER NOT NULL,
          time TEXT NOT NULL,
          venue TEXT NOT NULL,
          instructor TEXT,
          is_favorite INTEGER NOT NULL DEFAULT 0,
          enrolled INTEGER NOT NULL DEFAULT 0,
          reminder_on INTEGER NOT NULL DEFAULT 0,
          position INTEGER NOT NULL
        )
      ''');

  // ---------- courses (Homework 1) ----------

  Future<List<Course>> loadCourses() async {
    final rows = await (await database).query('courses', orderBy: 'position');
    return rows.map(Course.fromRow).toList();
  }

  /// Replaces the whole table with [courses], in their current order.
  Future<void> saveCourses(List<Course> courses) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('courses');
      for (var i = 0; i < courses.length; i++) {
        await txn.insert('courses', courses[i].toRow(i));
      }
    });
  }

  // Homework 3: raw rows for the debug screen
  Future<List<Map<String, Object?>>> rawRows(String table) async =>
      (await database).rawQuery('SELECT * FROM $table');

  // ---------- notes ----------

  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());

  // Step 5: LIKE '%q%' = "contains q"; ? placeholders keep it safe
  Future<List<Note>> search(String q) async {
    final db = await database;
    final rows = await db.query('notes',
        where: 'title LIKE ? OR body LIKE ?',
        whereArgs: ['%$q%', '%$q%'],
        orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<void> update(Note n) async => (await database)
      .update('notes', n.toRow(), where: 'id = ?', whereArgs: [n.id]);

  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);

  // ---------- profile (Step 24) ----------

  /// The saved profile, or null on first run.
  Future<Map<String, dynamic>?> loadProfile() async {
    final rows = await (await database)
        .query('profile', where: 'id = ?', whereArgs: [1]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveProfile(String nickname, String bio, String matric) async =>
      (await database).insert(
        'profile',
        {'id': 1, 'nickname': nickname, 'bio': bio, 'matric': matric},
        conflictAlgorithm: ConflictAlgorithm.replace, // insert or overwrite
      );
}

// In-class exercise (migrations on paper):
// (a) fresh installs, version 2:
//     CREATE TABLE notes (
//       id INTEGER PRIMARY KEY AUTOINCREMENT,
//       title TEXT NOT NULL,
//       body TEXT NOT NULL,
//       updated_at TEXT NOT NULL,
//       pinned INTEGER NOT NULL DEFAULT 0
//     )
// (b) existing users, version 1 -> 2, notes kept:
//     version: 2,
//     onUpgrade: (db, oldVersion, newVersion) async {
//       if (oldVersion < 2) {
//         await db.execute(
//             'ALTER TABLE notes ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0');
//       }
//     },
// (c) The notes belong to the user, not to the developer: an app update that
//     wipes them destroys work people can't get back and they would stop
//     trusting (and using) the app.
