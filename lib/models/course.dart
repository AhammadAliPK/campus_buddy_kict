import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final String time; // like '09:00-10:30'
  final String venue; // like 'LT A'
  final IconData icon;
  final String? instructor; // null = not known yet
  final bool isFavorite;   // ← NEW: true when the user stars this course
  final bool enrolled;     // ← NEW: true when the user enrolls in it
  final bool reminderOn;   // ← NEW: Week 10 bell

  // ← CHANGED: constructor now takes two optional extras in {curly braces}
  const Course(this.code, this.name, this.creditHours, this.day, this.time, this.venue, this.icon,
      {this.instructor, this.isFavorite = false, this.enrolled = false, this.reminderOn = false});

  // ← NEW method: make a copy with one difference
  Course copyWith({String? name, int? creditHours, bool? isFavorite, bool? enrolled, bool? reminderOn}) => Course(   // ← CHANGED   // ← CHANGED
    code, name ?? this.name, creditHours ?? this.creditHours, day, time, venue, icon,         // ← CHANGED
    instructor: instructor,
    isFavorite: isFavorite ?? this.isFavorite,
    enrolled: enrolled ?? this.enrolled,
    reminderOn: reminderOn ?? this.reminderOn,
  );
  
  // Week 11 HW: database row -> Course. SQLite has no bool, so 1 = true, 0 = false.
  factory Course.fromRow(Map<String, dynamic> row, IconData icon) => Course(
        row['code'] as String,
        row['name'] as String,
        row['creditHours'] as int,
        row['day'] as String,
        row['time'] as String,
        row['venue'] as String,
        icon,
        instructor: row['instructor'] as String?,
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
        'isFavorite': isFavorite ? 1 : 0,
        'enrolled': enrolled ? 1 : 0,
        'reminderOn': reminderOn ? 1 : 0,
      };
}
