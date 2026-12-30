import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final bool isFavorite; // true when the user stars this course
  final bool enrolled; // true when the user enrolls in it
  final String time; // class start time, e.g. '14:00'
  final bool reminderOn; // true when the bell reminder is scheduled

  const Course(this.code, this.name, this.creditHours, this.day, this.icon,
      {this.isFavorite = false,
      this.enrolled = false,
      this.time = '',
      this.reminderOn = false});

  // make a copy with one difference
  Course copyWith({
    String? name,
    int? creditHours,
    String? day,
    bool? isFavorite,
    bool? enrolled,
    String? time,
    bool? reminderOn,
  }) =>
      Course(
        code,
        name ?? this.name,
        creditHours ?? this.creditHours,
        day ?? this.day,
        icon,
        isFavorite: isFavorite ?? this.isFavorite,
        enrolled: enrolled ?? this.enrolled,
        time: time ?? this.time,
        reminderOn: reminderOn ?? this.reminderOn,
      );
}
