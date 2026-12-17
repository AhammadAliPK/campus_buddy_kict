import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';

/// Week 11 — one class owns the SQLite database; screens only call its methods.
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
        // Step 24 — one-row profile table (id is always 1)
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

  // ---------- notes ----------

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

  // ---------- profile (Step 24) ----------

  /// The saved profile row, or null on first run (nothing saved yet).
  Future<Map<String, Object?>?> loadProfile() async {
    final rows =
        await (await database).query('profile', where: 'id = 1', limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  /// Insert-or-replace the single profile row.
  Future<void> saveProfile(
      {required String nickname,
      required String bio,
      required String matric}) async {
    await (await database).insert(
      'profile',
      {'id': 1, 'nickname': nickname, 'bio': bio, 'matric': matric},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
