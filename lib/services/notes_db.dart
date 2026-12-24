import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';

class NotesDb {
  static final NotesDb instance = NotesDb._();
  NotesDb._();

  Future<Database>? _opening;

  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath();

    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            pinned INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await _createWeek11Tables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE notes ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0',
          );
          await _createWeek11Tables(db);
        }
      },
    );
  }

  Future<void> _createWeek11Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        nickname TEXT NOT NULL,
        bio TEXT NOT NULL,
        matric TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS courses (
        code TEXT PRIMARY KEY COLLATE NOCASE,
        name TEXT NOT NULL,
        credit_hours INTEGER NOT NULL,
        day TEXT NOT NULL,
        class_time TEXT NOT NULL,
        icon_code INTEGER NOT NULL,
        is_favorite INTEGER NOT NULL,
        enrolled INTEGER NOT NULL,
        reminder_enabled INTEGER NOT NULL,
        sort_order INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<Map<String, Object?>?> loadProfile() async {
    final db = await database;
    final rows = await db.query('profile', where: 'id = 1', limit: 1);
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
}
