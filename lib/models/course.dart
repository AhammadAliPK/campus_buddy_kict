// Muhammad Naqib bin Rosli · 2310795
import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final bool isFavorite;
  final bool enrolled;
  final String time; // Week 10: "HH:MM", '' = no time set
  final bool reminderOn; // Week 10: bell on/off

  const Course(this.code, this.name, this.creditHours, this.day, this.icon,
      {this.isFavorite = false,
      this.enrolled = false,
      this.time = '',
      this.reminderOn = false});

  // make a copy with any fields changed
  Course copyWith({
    String? code,
    String? name,
    int? creditHours,
    String? day,
    IconData? icon,
    bool? isFavorite,
    bool? enrolled,
    String? time,
    bool? reminderOn,
  }) =>
      Course(
        code ?? this.code,
        name ?? this.name,
        creditHours ?? this.creditHours,
        day ?? this.day,
        icon ?? this.icon,
        isFavorite: isFavorite ?? this.isFavorite,
        enrolled: enrolled ?? this.enrolled,
        time: time ?? this.time,
        reminderOn: reminderOn ?? this.reminderOn,
      );
}