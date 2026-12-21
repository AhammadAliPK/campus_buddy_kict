import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final String time;
  final String venue;
  final String? instructor;
  final bool isFavorite; // true when the user stars this course
  final bool enrolled; // true when the user enrolls in it
  final bool reminderOn; // Week 10: bell on = reminder scheduled

  const Course(this.code, this.name, this.creditHours, this.day, this.icon,
      this.time, this.venue,
      {this.instructor,
      this.isFavorite = false,
      this.enrolled = false,
      this.reminderOn = false});

  // Homework 1: icons a course can have. The database stores the icon's
  // codePoint; we map it back to one of these constant icons (a non-constant
  // IconData would break release builds).
  static const _icons = [
    Icons.phone_iphone, Icons.code, Icons.account_tree, Icons.storage,
    Icons.menu_book, Icons.auto_stories, Icons.book, Icons.computer,
  ];

  // Course -> database row (flags stored as 0/1)
  Map<String, dynamic> toRow(int position) => {
        'code': code,
        'name': name,
        'credit_hours': creditHours,
        'day': day,
        'icon': icon.codePoint,
        'time': time,
        'venue': venue,
        'instructor': instructor,
        'is_favorite': isFavorite ? 1 : 0,
        'enrolled': enrolled ? 1 : 0,
        'reminder_on': reminderOn ? 1 : 0,
        'position': position,
      };

  // database row -> Course
  factory Course.fromRow(Map<String, dynamic> row) => Course(
        row['code'] as String,
        row['name'] as String,
        row['credit_hours'] as int,
        row['day'] as String,
        _icons.firstWhere((i) => i.codePoint == row['icon'],
            orElse: () => Icons.book),
        row['time'] as String,
        row['venue'] as String,
        instructor: row['instructor'] as String?,
        isFavorite: row['is_favorite'] == 1,
        enrolled: row['enrolled'] == 1,
        reminderOn: row['reminder_on'] == 1,
      );

  // Make a copy with one difference
  Course copyWith({bool? isFavorite, bool? enrolled, bool? reminderOn}) =>
      Course(
        code, name, creditHours, day, icon, time, venue,
        instructor: instructor,
        isFavorite: isFavorite ?? this.isFavorite,
        enrolled: enrolled ?? this.enrolled,
        reminderOn: reminderOn ?? this.reminderOn,
      );
}
