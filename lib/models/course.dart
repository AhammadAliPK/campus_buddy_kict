import 'package:flutter/material.dart';

class Course {
  final String code, name, day;
  final int creditHours;
  final IconData icon;
  final String venue;
  final String? instructor;
  final bool isFavorite;
  final bool enrolled;
  final String time; // <- ADD
  final bool reminderOn; // <- ADD
  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.icon,
    this.venue,
    this.instructor, {
    this.isFavorite = false,
    this.enrolled = false,
    this.time = '', // <- ADD
    this.reminderOn = false, // <- ADD
 });

  Course copyWith({String? code,
    String? name,
    int? creditHours,
    String? day,
    IconData? icon,
    String? venue,
    String? instructor,
    bool? isFavorite,
    bool? enrolled,
    String? time,
    bool? reminderOn,}) =>
      Course(
        code ?? this.code,
        name ?? this.name,
        creditHours ?? this.creditHours,
        day ?? this.day,
        icon ?? this.icon,
        venue ?? this.venue,
        instructor ?? this.instructor,
        isFavorite: isFavorite ?? this.isFavorite,
        enrolled: enrolled ?? this.enrolled,
        time: time ?? this.time,
        reminderOn: reminderOn ?? this.reminderOn,
      );
}