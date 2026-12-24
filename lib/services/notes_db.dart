import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';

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
        // Step 24: one-row table for the profile (always id = 1)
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

  // ---------- Notes: the four CRUD operations ----------
  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());

  // Step 5: search title or body ("contains q")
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

  // ---------- Profile (Step 24) ----------
  // Returns the saved row, or null if the profile was never saved.
  Future<Map<String, dynamic>?> loadProfile() async {
    final rows = await (await database)
        .query('profile', where: 'id = ?', whereArgs: [1]);
    return rows.isEmpty ? null : rows.first;
  }

  // Insert the first time, overwrite row 1 after that.
  Future<void> saveProfile(String nickname, String bio, String matric) async =>
      (await database).insert(
        'profile',
        {'id': 1, 'nickname': nickname, 'bio': bio, 'matric': matric},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
}