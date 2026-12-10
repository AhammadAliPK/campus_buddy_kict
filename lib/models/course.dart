import 'package:flutter/material.dart';

class Course {
  final String code, name, day;
  final int creditHours;
  final IconData icon;
  final bool isFavorite;
  final bool enrolled;
  final String time; // <- ADD
  final bool reminderOn; // <- ADD
  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.icon, {
    this.isFavorite = false,
    this.enrolled = false,
    this.time = '', // <- ADD
    this.reminderOn = false, // <- ADD
  });

  Course copyWith({bool? isFavorite, bool? enrolled,
      String? time, bool? reminderOn}) =>                 // <- ADD
      Course(
        code,
        name,
        creditHours,
        day,
        icon,
        isFavorite: isFavorite ?? this.isFavorite,
        enrolled: enrolled ?? this.enrolled,
        time: time ?? this.time,                          // <- ADD
        reminderOn: reminderOn ?? this.reminderOn,        // <- ADD
      );
}
