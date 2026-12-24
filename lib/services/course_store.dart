import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../models/course.dart';
import 'notes_db.dart';

class CourseStore {
  CourseStore._();
  static final instance = CourseStore._();

  Future<void> _pending = Future<void>.value();

  static const _icons = [
    Icons.phone_iphone,
    Icons.code,
    Icons.storage,
    Icons.account_tree,
    Icons.wifi,
    Icons.book,
  ];

  Map<String, Object?> _row(Course c, int position) => {
    'code': c.code,
    'name': c.name,
    'credit_hours': c.creditHours,
    'day': c.day,
    'class_time': '${c.classTime.hour}:${c.classTime.minute}',
    'icon_code': c.icon.codePoint,
    'is_favorite': c.isFavorite ? 1 : 0,
    'enrolled': c.enrolled ? 1 : 0,
    'reminder_enabled': c.reminderEnabled ? 1 : 0,
    'sort_order': position,
  };

  Course _course(Map<String, Object?> row) {
    final time = (row['class_time'] as String).split(':');
    return Course(
      row['code'] as String,
      row['name'] as String,
      row['credit_hours'] as int,
      row['day'] as String,
      _icons.firstWhere(
        (icon) => icon.codePoint == row['icon_code'],
        orElse: () => Icons.book,
      ),
      classTime: TimeOfDay(
        hour: int.parse(time[0]),
        minute: int.parse(time[1]),
      ),
      isFavorite: row['is_favorite'] == 1,
      enrolled: row['enrolled'] == 1,
      reminderEnabled: row['reminder_enabled'] == 1,
    );
  }

  Future<List<Course>> load(List<Course> seed) async {
    final db = await NotesDb.instance.database;
    return db.transaction((txn) async {
      final flags = await txn.query(
        'app_meta',
        where: 'key = ?',
        whereArgs: ['courses_seeded'],
      );
      if (flags.isEmpty) {
        for (var i = 0; i < seed.length; i++) {
          await txn.insert(
            'courses',
            _row(seed[i], i),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
        await txn.insert('app_meta', {'key': 'courses_seeded', 'value': '1'});
      }
      final rows = await txn.query('courses', orderBy: 'sort_order');
      return rows.map(_course).toList();
    });
  }

  // Serialize snapshots so rapid taps cannot overwrite newer changes.
  Future<void> save(List<Course> courses) {
    final rows = [for (var i = 0; i < courses.length; i++) _row(courses[i], i)];
    final write = _pending.then((_) async {
      final db = await NotesDb.instance.database;
      await db.transaction((txn) async {
        await txn.delete('courses');
        for (final row in rows) {
          await txn.insert('courses', row);
        }
      });
    });
    _pending = write.then<void>((_) {}, onError: (Object e, StackTrace st) {});
    return write;
  }
}
