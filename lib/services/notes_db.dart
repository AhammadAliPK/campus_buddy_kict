import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:campus_buddy_kict/models/note.dart';

/// Storage contract for notes. Screens depend on this so tests can inject a
/// lightweight fake instead of opening SQLite.
abstract class NotesStore {
  Future<List<Note>> listAll();
  Future<List<Note>> search(String query);
  Future<int> insert(Note note);
  Future<void> update(Note note);
  Future<void> delete(int id);
}

/// SQLite-backed implementation of [NotesStore].
class NotesDb implements NotesStore {
  /// Shared app-wide database instance.
  static final NotesDb instance = NotesDb._();

  NotesDb._() : _factory = null, _path = null;

  /// Creates an isolated database, useful for tests with
  /// `sqflite_common_ffi`.
  NotesDb.forTesting(this._factory, this._path);

  final DatabaseFactory? _factory;
  final String? _path;

  Database? _db;
  Future<Database>? _opening;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) {
      return existing;
    }
    final pending = _opening;
    if (pending != null) {
      return pending;
    }
    final opening = _open();
    _opening = opening;
    try {
      final db = await opening;
      _db = db;
      return db;
    } catch (_) {
      _opening = null;
      rethrow;
    } finally {
      if (_db != null) {
        _opening = null;
      }
    }
  }

  Future<Database> _open() async {
    final factory = _factory ?? databaseFactory;
    final path =
        _path ??
        p.join(await factory.getDatabasesPath(), 'campus_buddy_kict.db');
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
CREATE TABLE notes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
''');
        },
      ),
    );
  }

  @override
  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC, id DESC');
    return rows.map(Note.fromRow).toList();
  }

  @override
  Future<List<Note>> search(String query) async {
    final needle = query.trim();
    if (needle.isEmpty) {
      return listAll();
    }
    final db = await database;
    final escaped = needle
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    final pattern = '%$escaped%';
    final rows = await db.query(
      'notes',
      where: r"title LIKE ? ESCAPE '\' OR body LIKE ? ESCAPE '\'",
      whereArgs: [pattern, pattern],
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(Note.fromRow).toList();
  }

  @override
  Future<int> insert(Note note) async {
    final db = await database;
    return db.insert('notes', note.toRow());
  }

  @override
  Future<void> update(Note note) async {
    final id = note.id;
    if (id == null) {
      throw ArgumentError('Cannot update a note without an id');
    }
    final db = await database;
    final row = note.toRow()..remove('id');
    await db.update('notes', row, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> delete(int id) async {
    final db = await database;
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  /// Closes the underlying database. Mostly used by tests.
  Future<void> close() async {
    final db = _db;
    _db = null;
    _opening = null;
    await db?.close();
  }
}
