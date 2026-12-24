import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:campus_buddy_kict/models/course.dart';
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

  Future<void> _createCoursesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS courses (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        day TEXT NOT NULL,
        time TEXT NOT NULL,
        credit_hours INTEGER NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        enrolled INTEGER NOT NULL DEFAULT 0,
        reminder_on INTEGER NOT NULL DEFAULT 0,
        icon_code INTEGER NOT NULL
      )
    ''');
  }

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
        await _createCoursesTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createProfileTable(db);
        }
        if (oldVersion < 3) {
          await _createCoursesTable(db);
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

  Future<List<Map<String, dynamic>>> rawNotes() async {
    final db = await database;
    return db.rawQuery('SELECT * FROM notes');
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

  static const _knownIcons = [
    Icons.phone_iphone,
    Icons.code,
    Icons.storage,
    Icons.web,
    Icons.account_tree,
    Icons.auto_stories,
  ];

  static IconData _iconFromCode(int? codePoint) {
    for (final icon in _knownIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    return Icons.auto_stories;
  }

  Future<List<Course>> listCourses() async {
    final db = await database;
    final rows = await db.query('courses', orderBy: 'rowid');
    return rows
        .map(
          (row) => Course(
            row['code'] as String,
            row['name'] as String,
            row['credit_hours'] as int,
            row['day'] as String,
            _iconFromCode(row['icon_code'] as int?),
            isFavorite: (row['is_favorite'] as int? ?? 0) == 1,
            enrolled: (row['enrolled'] as int? ?? 0) == 1,
            time: row['time'] as String? ?? '',
            reminderOn: (row['reminder_on'] as int? ?? 0) == 1,
          ),
        )
        .toList();
  }

  Future<void> replaceCourses(List<Course> courses) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('courses');
      for (final c in courses) {
        await txn.insert('courses', {
          'code': c.code,
          'name': c.name,
          'day': c.day,
          'time': c.time,
          'credit_hours': c.creditHours,
          'is_favorite': c.isFavorite ? 1 : 0,
          'enrolled': c.enrolled ? 1 : 0,
          'reminder_on': c.reminderOn ? 1 : 0,
          'icon_code': c.icon.codePoint,
        });
      }
    });
  }
}
