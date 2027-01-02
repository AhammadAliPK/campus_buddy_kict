import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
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
        // Step 24: the profile lives here too — a single row with id = 1.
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

  // ---- profile: one row, id = 1 ----

  /// The saved profile, or null if it was never saved (first run).
  Future<({String nickname, String bio, String matric})?> loadProfile() async {
    final rows = await (await database)
        .query('profile', where: 'id = ?', whereArgs: [1], limit: 1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    return (
      nickname: row['nickname'] as String,
      bio: row['bio'] as String,
      matric: row['matric'] as String,
    );
  }

  /// Insert the row the first time, overwrite it after that.
  Future<void> saveProfile(
          {required String nickname,
          required String bio,
          required String matric}) async =>
      (await database).insert(
        'profile',
        {'id': 1, 'nickname': nickname, 'bio': bio, 'matric': matric},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
}
