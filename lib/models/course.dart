import 'package:flutter/material.dart';

/// A course in the student's timetable.
///
/// This class holds data only — no layout or behaviour. Everything is `final`,
/// so a Course can never change after it is made. To "change" one we make a
/// copy with [copyWith].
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
    this.icon, {
    this.time = '—',
    this.venue = '—',
    this.instructor,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false,
  });

  /// Make a copy of this course with one or more differences.
  Course copyWith({
    String? code,
    String? name,
    int? creditHours,
    String? day,
    IconData? icon,
    String? time,
    String? venue,
    String? instructor,
    bool? isFavorite,
    bool? enrolled,
    bool? reminderOn,
  }) {
    return Course(
      code ?? this.code,
      name ?? this.name,
      creditHours ?? this.creditHours,
      day ?? this.day,
      icon ?? this.icon,
      time: time ?? this.time,
      venue: venue ?? this.venue,
      instructor: instructor ?? this.instructor,
      isFavorite: isFavorite ?? this.isFavorite,
      enrolled: enrolled ?? this.enrolled,
      reminderOn: reminderOn ?? this.reminderOn,
    );
  }
}
