import 'package:campus_buddy_kict/models/note.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class NotesDb {
  static final NotesDb instance = NotesDb._();

  NotesDb._();

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath();
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 3,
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
        await _createCourseTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createProfileTable(db);
        if (oldVersion < 3) await _createCourseTables(db);
      },
    );
  }

  Future<void> _createProfileTable(Database db) => db.execute('''
    CREATE TABLE profile (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      nickname TEXT NOT NULL,
      bio TEXT NOT NULL,
      matric TEXT NOT NULL
    )
  ''');

  Future<void> _createCourseTables(Database db) async {
    await db.execute('''
      CREATE TABLE courses (
        code TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        credit_hours INTEGER NOT NULL,
        day TEXT NOT NULL,
        icon INTEGER NOT NULL,
        time TEXT NOT NULL,
        venue TEXT NOT NULL,
        instructor TEXT,
        is_favorite INTEGER NOT NULL,
        enrolled INTEGER NOT NULL,
        reminder_on INTEGER NOT NULL,
        position INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE course_setup (
        id INTEGER PRIMARY KEY CHECK (id = 1)
      )
    ''');
  }

  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  Future<int> insert(Note note) async =>
      (await database).insert('notes', note.toRow());

  Future<List<Note>> search(String query) async {
    final db = await database;
    final rows = await db.query(
      'notes',
      where: 'title LIKE ? OR body LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'updated_at DESC',
    );
    return rows.map(Note.fromRow).toList();
  }

  Future<void> update(Note note) async => (await database).update(
    'notes',
    note.toRow(),
    where: 'id = ?',
    whereArgs: [note.id],
  );

  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);

  Future<Map<String, Object?>?> loadProfile() async {
    final rows = await (await database).query(
      'profile',
      where: 'id = ?',
      whereArgs: [1],
    );
    return rows.singleOrNull;
  }

  Future<void> saveProfile({
    required String nickname,
    required String bio,
    required String matric,
  }) async {
    await (await database).insert('profile', {
      'id': 1,
      'nickname': nickname,
      'bio': bio,
      'matric': matric,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
