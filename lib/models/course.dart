import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final bool reminderOn;

  final String time;
  final String venue;
  final String? instructor;

  final bool isFavorite;
  final bool enrolled;

  const Course({
    required this.code,
    required this.name,
    required this.creditHours,
    required this.day,
    required this.icon,
    required this.time,
    required this.venue,
    this.instructor,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false,
  });

  Course copyWith({
    String? code,
    String? name,
    int? creditHours,
    String? day,
    IconData? icon,
    String? time,
    String? venue,
    String? instructor,
    bool? isFavorite,
    bool? enrolled,
    bool? reminderOn,
  }) {
    return Course(
      code: code ?? this.code,
      name: name ?? this.name,
      creditHours: creditHours ?? this.creditHours,
      day: day ?? this.day,
      icon: icon ?? this.icon,
      time: time ?? this.time,
      venue: venue ?? this.venue,
      instructor: instructor ?? this.instructor,
      isFavorite: isFavorite ?? this.isFavorite,
      enrolled: enrolled ?? this.enrolled,
      reminderOn: reminderOn ?? this.reminderOn,
    );
  }

  // Week 11: Convert a Course into a SQLite row.
  Map<String, dynamic> toRow() {
    return {
      'code': code,
      'name': name,
      'credit_hours': creditHours,
      'day': day,
      'time': time,
      'venue': venue,
      'instructor': instructor,
      'icon_code': icon.codePoint,
      'is_favorite': isFavorite ? 1 : 0,
      'enrolled': enrolled ? 1 : 0,
      'reminder_on': reminderOn ? 1 : 0,
    };
  }

  // Week 11: Convert a SQLite row into a Course.
  factory Course.fromRow(Map<String, dynamic> row) {
    return Course(
      code: row['code'] as String,
      name: row['name'] as String,
      creditHours: row['credit_hours'] as int,
      day: row['day'] as String,
      time: row['time'] as String,
      venue: row['venue'] as String,
      instructor: row['instructor'] as String?,
      icon: _restoreIcon(row['icon_code'] as int),
      isFavorite: row['is_favorite'] == 1,
      enrolled: row['enrolled'] == 1,
      reminderOn: row['reminder_on'] == 1,
    );
  }

  static IconData _restoreIcon(int codePoint) {
    const icons = [
      Icons.phone_android,
      Icons.computer,
      Icons.code,
      Icons.storage,
      Icons.wifi,
      Icons.school,
      Icons.book,
      Icons.menu_book,
      Icons.class_,
      Icons.science,
      Icons.calculate,
      Icons.language,
      Icons.business,
      Icons.memory,
    ];

    for (final icon in icons) {
      if (icon.codePoint == codePoint) {
        return icon;
      }
    }

    return Icons.school;
  }
}
