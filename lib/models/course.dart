import 'package:flutter/material.dart';

class Course {
  final String code, name, day;
  final int creditHours;
  final IconData icon;
  final String time, venue;
  final String? instructor;
  final bool isFavorite;
  final bool enrolled;
  final bool reminderOn; // <- ADD

  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.icon,
    this.time,
    this.venue, {
    this.instructor,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false, // <- ADD
  });

  Course copyWith({
    bool? isFavorite,
    bool? enrolled,
    String? time,
    bool? reminderOn, // <- ADD
  }) =>
      Course(
        code,
        name,
        creditHours,
        day,
        icon,
        time ?? this.time,
        venue,
        instructor: instructor,
        isFavorite: isFavorite ?? this.isFavorite,
        enrolled: enrolled ?? this.enrolled,
        reminderOn: reminderOn ?? this.reminderOn, // <- ADD
      );
}