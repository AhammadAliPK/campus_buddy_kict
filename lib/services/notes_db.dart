
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

import 'package:campus_buddy_kict/models/note.dart';

class NotesDb {
  // Singleton: one shared database instance.
  static final NotesDb instance = NotesDb._();

  NotesDb._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  // Open or create the database.
  Future<Database> _open() async {
    final dbFolder = await getDatabasesPath();

    return openDatabase(
      p.join(dbFolder, 'campus_buddy_kict.db'),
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
    );
  }

  // Retrieve all notes, newest first.
  Future<List<Note>> listAll() async {
    final db = await database;

    final rows = await db.query(
      'notes',
      orderBy: 'updated_at DESC',
    );

    return rows.map((row) => Note.fromRow(row)).toList();
  }

  // Insert a new note.
  Future<int> insert(Note note) async {
    final db = await database;
    return db.insert('notes', note.toRow());
  }

  // Search notes by title or body.
  Future<List<Note>> search(String query) async {
    final db = await database;

    final rows = await db.query(
      'notes',
      where: 'title LIKE ? OR body LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'updated_at DESC',
    );

    return rows.map((row) => Note.fromRow(row)).toList();
  }

  // Update an existing note.
  Future<void> update(Note note) async {
    final db = await database;

    await db.update(
      'notes',
      note.toRow(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  // Delete a note.
  Future<void> delete(int id) async {
    final db = await database;

    await db.delete(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Close the database when needed.
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
