import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final String time; // e.g. '09:00–10:30'
  final String venue; // e.g. 'LT A'
  final IconData icon;
  final String? instructor; // may be missing
  final bool isFavorite; // ← NEW: true when the user stars this course
  final bool enrolled; // ← NEW: true when the user enrolls in it
  // Week 10 Step 12: `time` already exists above (since Week 5), so only
  // the reminder flag is new — a second `time` field would not compile
  final bool reminderOn; // <- ADD: the bell on the course row

  // ← CHANGED: optional extras in {curly braces}
  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.time,
    this.venue,
    this.icon, {
    this.instructor,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false, // <- ADD
  });

  // ← NEW method: make a copy with one difference
  Course copyWith({
    bool? isFavorite,
    bool? enrolled,
    String? time, // <- ADD
    bool? reminderOn, // <- ADD
  }) => Course(
    code,
    name,
    creditHours,
    day,
    time ?? this.time, // <- UPDATE
    venue,
    icon,
    instructor: instructor,
    isFavorite: isFavorite ?? this.isFavorite,
    enrolled: enrolled ?? this.enrolled,
    reminderOn: reminderOn ?? this.reminderOn, // <- ADD
  );
}
