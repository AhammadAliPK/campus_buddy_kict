import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final String time;
  final String venue;
  final String? instructor; // Nullable for unknown instructors
  final bool isFavorite;
  final bool isEnrolled;
  final bool reminderOn;

  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.icon,
    this.time,
    this.venue, [
    this.instructor,
    this.isFavorite = false,
    this.isEnrolled = false,
    this.reminderOn = false,
  ]);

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
    bool? isEnrolled,
    bool? reminderOn,
  }) =>
      Course(
        code ?? this.code,
        name ?? this.name,
        creditHours ?? this.creditHours,
        day ?? this.day,
        icon ?? this.icon,
        time ?? this.time,
        venue ?? this.venue,
        instructor ?? this.instructor,
        isFavorite ?? this.isFavorite,
        isEnrolled ?? this.isEnrolled,
        reminderOn ?? this.reminderOn,
      );
}