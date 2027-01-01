import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/models/note.dart';

typedef DbRow = Map<String, Object?>;

class ProfileRecord {
  final String nickname;
  final String bio;
  final String matric;

  const ProfileRecord({
    required this.nickname,
    required this.bio,
    required this.matric,
  });
}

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

        await db.execute('''
          CREATE TABLE profile (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            nickname TEXT NOT NULL,
            bio TEXT NOT NULL,
            matric TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE courses (
            code TEXT PRIMARY KEY UNIQUE,
            name TEXT NOT NULL,
            credit_hours INTEGER NOT NULL,
            day TEXT NOT NULL,
            time TEXT NOT NULL,
            venue TEXT NOT NULL,
            instructor TEXT,
            icon_code INTEGER NOT NULL,
            is_favourite INTEGER NOT NULL DEFAULT 0,
            enrolled INTEGER NOT NULL DEFAULT 0,
            reminder_on INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS profile (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              nickname TEXT NOT NULL,
              bio TEXT NOT NULL,
              matric TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS courses (
              code TEXT PRIMARY KEY UNIQUE,
              name TEXT NOT NULL,
              credit_hours INTEGER NOT NULL,
              day TEXT NOT NULL,
              time TEXT NOT NULL,
              venue TEXT NOT NULL,
              instructor TEXT,
              icon_code INTEGER NOT NULL,
              is_favourite INTEGER NOT NULL DEFAULT 0,
              enrolled INTEGER NOT NULL DEFAULT 0,
              reminder_on INTEGER NOT NULL DEFAULT 0
            )
          ''');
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

  Future<void> delete(int id) async => (await database).delete(
        'notes',
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<List<DbRow>> rawDumpNotes() async {
    final db = await database;
    return db.rawQuery('SELECT * FROM notes ORDER BY id DESC');
  }

  Future<String> rawDumpNotesPretty() async {
    final rows = await rawDumpNotes();
    if (rows.isEmpty) return '[] (0 rows)';
    return const JsonEncoder.withIndent('  ').convert(rows);
  }

  Future<ProfileRecord?> getProfile() async {
    final db = await database;
    final rows = await db.query(
      'profile',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return ProfileRecord(
      nickname: row['nickname'] as String,
      bio: row['bio'] as String,
      matric: row['matric'] as String,
    );
  }

  Future<void> saveProfile(ProfileRecord profile) async {
    final db = await database;
    await db.insert(
      'profile',
      {
        'id': 1,
        'nickname': profile.nickname,
        'bio': profile.bio,
        'matric': profile.matric,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Course>> loadOrSeedCourses() async {
    final db = await database;
    final countResult = await db.rawQuery('SELECT COUNT(*) AS cnt FROM courses');
    final count = (countResult.first['cnt'] as int?) ?? 0;

    if (count == 0) {
      for (final c in sampleCourses) {
        await upsertCourse(c);
      }
    }

    final rows = await db.query('courses');
    return rows.map(_courseFromRow).toList();
  }

  Future<void> upsertCourse(Course c) async {
    final db = await database;
    await db.insert(
      'courses',
      {
        'code': c.code,
        'name': c.name,
        'credit_hours': c.creditHours,
        'day': c.day,
        'time': c.time,
        'venue': c.venue,
        'instructor': c.instructor,
        'icon_code': c.icon.codePoint,
        'is_favourite': c.isFavourite ? 1 : 0,
        'enrolled': c.enrolled ? 1 : 0,
        'reminder_on': c.reminderOn ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCourse(String code) async {
    final db = await database;
    await db.delete('courses', where: 'code = ?', whereArgs: [code]);
  }

  Course _courseFromRow(DbRow row) => Course(
        row['code'] as String,
        row['name'] as String,
        row['credit_hours'] as int,
        row['day'] as String,
        row['venue'] as String,
        IconData(
          row['icon_code'] as int,
          fontFamily: 'MaterialIcons',
        ),
        instructor: row['instructor'] as String?,
        time: row['time'] as String,
        isFavourite: ((row['is_favourite'] as int?) ?? 0) == 1,
        enrolled: ((row['enrolled'] as int?) ?? 0) == 1,
        reminderOn: ((row['reminder_on'] as int?) ?? 0) == 1,
      );
}