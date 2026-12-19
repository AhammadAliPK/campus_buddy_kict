import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final String lecturer;
  final String day;
  final String time;
  final int creditHours;
  final IconData icon;
  final bool isFavorite;
  final bool enrolled;
  final bool reminderOn;

  const Course({
    required this.code,
    required this.name,
    required this.lecturer,
    required this.day,
    required this.time,
    this.creditHours = 3,
    this.icon = Icons.book,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false,
  });

  // Week 11 homework: courses table rows (Assignment 8 continued, item 1).
  // IconData cannot live in SQLite, so we store its codePoint and rebuild
  // the Material icon from it on the way back.
  Map<String, dynamic> toRow() => {
    'code': code,
    'name': name,
    'lecturer': lecturer,
    'day': day,
    'time': time,
    'credit_hours': creditHours,
    'icon_code_point': icon.codePoint,
    'is_favorite': isFavorite ? 1 : 0,
    'enrolled': enrolled ? 1 : 0,
    'reminder_on': reminderOn ? 1 : 0,
  };

  factory Course.fromRow(Map<String, dynamic> row) => Course(
    code: row['code'] as String,
    name: row['name'] as String,
    lecturer: (row['lecturer'] as String?) ?? '',
    day: row['day'] as String,
    time: row['time'] as String,
    creditHours: (row['credit_hours'] as num?)?.toInt() ?? 3,
    icon: IconData(
      // IconData's constructor is const, but a codePoint read from
      // SQLite can only be a runtime value — hence the ignore.
      // ignore: non_const_argument_for_const_parameter
      (row['icon_code_point'] as num?)?.toInt() ?? Icons.book.codePoint,
      fontFamily: 'MaterialIcons',
    ),
    isFavorite: (row['is_favorite'] as num?)?.toInt() == 1,
    enrolled: (row['enrolled'] as num?)?.toInt() == 1,
    reminderOn: (row['reminder_on'] as num?)?.toInt() == 1,
  );

  Course copyWith({
    String? code,
    String? name,
    String? lecturer,
    String? day,
    String? time,
    int? creditHours,
    IconData? icon,
    bool? isFavorite,
    bool? enrolled,
    bool? reminderOn,
  }) => Course(
    code: code ?? this.code,
    name: name ?? this.name,
    lecturer: lecturer ?? this.lecturer,
    day: day ?? this.day,
    time: time ?? this.time,
    creditHours: creditHours ?? this.creditHours,
    icon: icon ?? this.icon,
    isFavorite: isFavorite ?? this.isFavorite,
    enrolled: enrolled ?? this.enrolled,
    reminderOn: reminderOn ?? this.reminderOn,
  );
}
