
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

  final bool isFavorite;
  final bool enrolled;
  final bool reminderOn;

  const Course(
      this.code,
      this.name,
      this.creditHours,
      this.day,
      this.icon,
      this.time,
      this.venue,
      this.instructor, {
        this.isFavorite = false,
        this.enrolled = false,
        this.reminderOn = false,
      });

  Course.fromDatabase(
      this.code,
      this.name,
      this.creditHours,
      this.day,
      this.icon,
      this.time,
      this.venue,
      this.instructor, {
        this.isFavorite = false,
        this.enrolled = false,
        this.reminderOn = false,
      });

  // Convert SQLite row into Course
  factory Course.fromRow(Map<String, dynamic> row) {
    return Course.fromDatabase(
      row['code'] as String,
      row['name'] as String,
      row['creditHours'] as int,
      row['day'] as String,
      IconData(
        // ignore: non_const_argument_for_const_parameter
        row['icon'] as int,
        fontFamily: 'MaterialIcons',
      ),
      row['time'] as String,
      row['venue'] as String,
      row['instructor'] as String?,
      isFavorite: (row['isFavorite'] as int) == 1,
      enrolled: (row['enrolled'] as int) == 1,
      reminderOn: (row['reminderOn'] as int) == 1,
    );
  }

  // Convert Course into SQLite row
  Map<String, dynamic> toRow() {
    return {
      'code': code,
      'name': name,
      'creditHours': creditHours,
      'day': day,
      'icon': icon.codePoint,
      'time': time,
      'venue': venue,
      'instructor': instructor,
      'isFavorite': isFavorite ? 1 : 0,
      'enrolled': enrolled ? 1 : 0,
      'reminderOn': reminderOn ? 1 : 0,
    };
  }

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
      code ?? this.code,
      name ?? this.name,
      creditHours ?? this.creditHours,
      day ?? this.day,
      icon ?? this.icon,
      time ?? this.time,
      venue ?? this.venue,
      instructor ?? this.instructor,
      isFavorite: isFavorite ?? this.isFavorite,
      enrolled: enrolled ?? this.enrolled,
      reminderOn: reminderOn ?? this.reminderOn,
    );
  }
}
