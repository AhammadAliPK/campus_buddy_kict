import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final String time;
  final String venue;
  final IconData icon;
  final String instructor;
  final bool isFavorite;
  final bool enrolled;
  final bool reminderOn;

  const Course(
    this.code, this.name, this.creditHours, this.day, this.time, this.venue, this.icon,
    {
      this.instructor = "TBA",
      this.isFavorite = false,
      this.enrolled = false,
      this.reminderOn = false,
    });

  Course copyWith({String? instructor, bool? isFavorite, bool? enrolled,
      bool? reminderOn}) => Course(
      code, name, creditHours, day, time, venue, icon,
      instructor: instructor ?? this.instructor,
      isFavorite: isFavorite ?? this.isFavorite,
      enrolled: enrolled ?? this.enrolled,
      reminderOn: reminderOn ?? this.reminderOn,
    );

  static const _icons = [Icons.phone_iphone, Icons.bolt, Icons.computer,
      Icons.sunny, Icons.water, Icons.auto_stories];

  factory Course.fromRow(Map<String, dynamic> row) => Course(
      row['code'] as String,
      row['name'] as String,
      row['creditHours'] as int,
      row['day'] as String,
      row['time'] as String,
      row['venue'] as String,
      _icons.firstWhere((i) => i.codePoint == row['icon'],
          orElse: () => Icons.auto_stories),
      instructor: row['instructor'] as String,
      isFavorite: row['isFavorite'] == 1,
      enrolled: row['enrolled'] == 1,
      reminderOn: row['reminderOn'] == 1,
    );

  Map<String, dynamic> toRow() => {
      'code': code,
      'name': name,
      'creditHours': creditHours,
      'day': day,
      'time': time,
      'venue': venue,
      'instructor': instructor,
      'icon': icon.codePoint,
      'isFavorite': isFavorite ? 1 : 0,
      'enrolled': enrolled ? 1 : 0,
      'reminderOn': reminderOn ? 1 : 0,
    };
}