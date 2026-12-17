import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final bool isFavorite;
  final bool enrolled;
  final String time; // Week 10 — 'HH:MM', '' = no class time yet
  final bool reminderOn; // Week 10 — bell on/off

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
}
