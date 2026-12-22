import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/note.dart';

class NotesDb {
  NotesDb._();
  static final NotesDb instance = NotesDb._();

  Database? _db;

  Future<Database> _open() async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dbPath, 'campus_buddy.db'),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            body TEXT NOT NULL DEFAULT '',
            updated TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE profile (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS profile (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        }
      },
    );
    return _db!;
  }

  // ── Notes CRUD ──

  Future<List<Note>> listAll() async {
    final db = await _open();
    final rows = await db.query('notes', orderBy: 'updated DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note note) async {
    final db = await _open();
    return db.insert('notes', note.toRow());
  }

  Future<int> update(Note note) async {
    final db = await _open();
    return db.update('notes', note.toRow(), where: 'id = ?', whereArgs: [note.id]);
  }

  Future<int> delete(int id) async {
    final db = await _open();
    return db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Note>> search(String query) async {
    final db = await _open();
    final rows = await db.query(
      'notes',
      where: 'title LIKE ? OR body LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'updated DESC',
    );
    return rows.map(Note.fromRow).toList();
  }

  // ── Profile persistence ──

  Future<String?> getProfile(String key) async {
    final db = await _open();
    final rows = await db.query('profile', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> setProfile(String key, String value) async {
    final db = await _open();
    await db.insert('profile', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
