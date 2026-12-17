import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final bool isFavorite; // true when the user stars this course
  final bool enrolled; // true when the user enrolls in it
  final String time; // Week 10: class start time, e.g. '14:00'
  final bool reminderOn; // Week 10: is the bell on?

  const Course(this.code, this.name, this.creditHours, this.day, this.icon,
      {this.isFavorite = false,
      this.enrolled = false,
      this.time = '',
      this.reminderOn = false});

  // make a copy with one difference
  Course copyWith(
          {bool? isFavorite, bool? enrolled, String? time, bool? reminderOn}) =>
      Course(
        code, name, creditHours, day, icon,
        isFavorite: isFavorite ?? this.isFavorite,
        enrolled: enrolled ?? this.enrolled,
        time: time ?? this.time,
        reminderOn: reminderOn ?? this.reminderOn,
      );
}