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
    this.venue, {
    this.instructor,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false,
  });

  Course copyWith({bool? isFavorite, bool? enrolled, bool? reminderOn}) =>
      Course(
        code,
        name,
        creditHours,
        day,
        icon,
        time,
        venue,
        instructor: instructor,
        isFavorite: isFavorite ?? this.isFavorite,
        enrolled: enrolled ?? this.enrolled,
        reminderOn: reminderOn ?? this.reminderOn,
      );
}
