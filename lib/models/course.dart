import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final bool isFavorite;
  final bool enrolled;

  // Week 10: Class reminders
  final TimeOfDay classTime;
  final bool reminderEnabled;

  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.icon, {
    this.isFavorite = false,
    this.enrolled = false,
    this.classTime = const TimeOfDay(hour: 9, minute: 0),
    this.reminderEnabled = false,
  });

  Course copyWith({
    bool? isFavorite,
    bool? enrolled,
    TimeOfDay? classTime,
    bool? reminderEnabled,
  }) {
    return Course(
      code,
      name,
      creditHours,
      day,
      icon,
      isFavorite: isFavorite ?? this.isFavorite,
      enrolled: enrolled ?? this.enrolled,
      classTime: classTime ?? this.classTime,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    );
  }
}
