
import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;

  final bool isFavorite;
  final bool enrolled;

  final String time;
  final bool reminderOn;

  const Course(
      this.code,
      this.name,
      this.creditHours,
      this.day,
      this.icon, {
        this.isFavorite = false,
        this.enrolled = false,
        this.time = '',
        this.reminderOn = false,
      });

  Course copyWith({
    bool? isFavorite,
    bool? enrolled,
    String? time,
    bool? reminderOn,
  }) =>
      Course(
        code,
        name,
        creditHours,
        day,
        icon,
        isFavorite: isFavorite ?? this.isFavorite,
        enrolled: enrolled ?? this.enrolled,
        time: time ?? this.time,
        reminderOn: reminderOn ?? this.reminderOn,
      );

  // Week 11 Homework 1: Convert Course to SQLite row
  Map<String, dynamic> toRow() => {
    'code': code,
    'name': name,
    'creditHours': creditHours,
    'day': day,
    'icon': icon.codePoint,
    'time': time,
    'isFavorite': isFavorite ? 1 : 0,
    'enrolled': enrolled ? 1 : 0,
    'reminderOn': reminderOn ? 1 : 0,
  };

  factory Course.fromRow(Map<String, dynamic> row) => Course(
    row['code'] as String,
    row['name'] as String,
    row['creditHours'] as int,
    row['day'] as String,
    _iconFromCode(row['icon'] as int),
    time: row['time'] as String,
    isFavorite: row['isFavorite'] == 1,
    enrolled: row['enrolled'] == 1,
    reminderOn: row['reminderOn'] == 1,
  );
  static IconData _iconFromCode(int codePoint) {
    const icons = [
      Icons.phone_android,
      Icons.computer,
      Icons.code,
      Icons.security,
      Icons.network_check,
      Icons.calculate,
      Icons.school,
      Icons.people,
      Icons.book,
      Icons.memory,
      Icons.storage,
      Icons.router,
      Icons.groups,
    ];

    for (final icon in icons) {
      if (icon.codePoint == codePoint) {
        return icon;
      }
    }

    return Icons.school;
  }
}
