import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final bool isFavorite;
  final bool enrolled;
  final String time;        // Week 10 — 'HH:MM', '' = no time set
  final bool reminderOn;    // Week 10 — is the bell on?

  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.icon, {
    this.isFavorite = false,
    this.enrolled = false,
    this.time = '',         // Week 10
    this.reminderOn = false, // Week 10
  });

  Course copyWith({
    bool? isFavorite,
    bool? enrolled,
    String? time,        // Week 10
    bool? reminderOn,    // Week 10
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
}