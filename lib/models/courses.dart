import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  // final String time;        // ← Added time
  // final String venue;       // ← Added venue
  // final String? instructor;

  final bool isFavorite;
  final bool enrolled;
  final String time;
  final bool reminderOn;

  const Course(this.code, this.name, this.creditHours, this.day, this.icon,
      {this.isFavorite = false,
      this.enrolled = false,
      this.time = '',
      this.reminderOn = false});

  Course copyWith({
    String? code,
    String? name,
    int? creditHours,
    String? day,
    bool? isFavorite,
    bool? enrolled,
    String? time,
    bool? reminderOn,
  }) => Course(
    code ?? this.code,
    name ?? this.name,
    creditHours ?? this.creditHours,
    day ?? this.day,
    icon,
    isFavorite: isFavorite ?? this.isFavorite,
    enrolled: enrolled ?? this.enrolled,
    time: time ?? this.time,
    reminderOn: reminderOn ?? this.reminderOn,
  );
}
