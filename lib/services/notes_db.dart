import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:campus_buddy_kict/models/note.dart';

/// Week 11 — the database helper. One object owns the database file and
/// offers typed async methods; screens never see SQL.
///
/// It is a singleton (NotesDb.instance) so the app has ONE open handle and
/// one place where the table is created.
class NotesDb {
  static final NotesDb instance = NotesDb._();
  NotesDb._(); // private constructor: nobody else can make a second one

  Database? _db;
  // Open the file the first time someone asks, then reuse it.
  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath(); // the app's private folder
    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
      version: 1,
      // runs only when the file is created for the first time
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
    );
  }

  /// SELECT * FROM notes ORDER BY updated_at DESC — newest first.
  Future<List<Note>> listAll() async {
    final db = await database;
    final rows = await db.query('notes', orderBy: 'updated_at DESC');
    return rows.map(Note.fromRow).toList();
  }

  /// Handout §6c teaser — WHERE title LIKE ?
  /// The ? keeps the user's text as a VALUE, never as SQL.
  Future<List<Note>> search(String text) async {
    final db = await database;
    final rows = await db.query(
      'notes',
      where: 'title LIKE ?',
      whereArgs: ['%$text%'], // % = "anything" on both sides
      orderBy: 'updated_at DESC',
    );
    return rows.map(Note.fromRow).toList();
  }

  /// INSERT — returns the id the database gave the new row.
  Future<int> insert(Note n) async =>
      (await database).insert('notes', n.toRow());

  /// UPDATE ... WHERE id = ?
  Future<void> update(Note n) async => (await database).update(
    'notes',
    n.toRow(),
    where: 'id = ?',
    whereArgs: [n.id],
  );

  /// DELETE ... WHERE id = ?
  Future<void> delete(int id) async =>
      (await database).delete('notes', where: 'id = ?', whereArgs: [id]);
}
