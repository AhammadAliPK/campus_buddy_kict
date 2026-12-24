import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/note.dart';

class NotesDb {
  static final NotesDb instance = NotesDb._();
  NotesDb._();

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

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
            updated_at TEXT NOT NULL
          )
        ''');
        await _createProfileTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createProfileTable(db);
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

  Future<void> update(Note n) async => (await database).update(
    'notes',
    n.toRow(),
    where: 'id = ?',
    whereArgs: [n.id],
  );

  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);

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

  Future<Map<String, dynamic>?> getProfile() async {
    final db = await database;
    final rows = await db.query(
      'profile',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveProfile({
    required String nickname,
    required String bio,
    required String matric,
  }) async {
    final db = await database;
    await db.insert('profile', {
      'id': 1,
      'nickname': nickname,
      'bio': bio,
      'matric': matric,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
