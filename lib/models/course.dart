import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final String time;
  final String venue;
  final String? instructor;
  final IconData icon;
  final bool isFavourite;
  final bool enrolled;
  final bool reminderOn;

  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.venue,
    this.icon, {
    this.instructor,
    this.isFavourite = false,
    this.enrolled = false,
    this.time = '',
    this.reminderOn = false,
  });

  Course copyWith({
    String? name,
    int? creditHours,
    bool? isFavourite,
    bool? enrolled,
    String? time,
    bool? reminderOn,
  }) =>
      Course(
        code,
        name ?? this.name,
        creditHours ?? this.creditHours,
        day,
        venue,
        icon,
        instructor: instructor,
        isFavourite: isFavourite ?? this.isFavourite,
        enrolled: enrolled ?? this.enrolled,
        time: time ?? this.time,
        reminderOn: reminderOn ?? this.reminderOn,
      );
}