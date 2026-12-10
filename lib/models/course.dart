import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final bool isFavorite;   // ← NEW: true when the user stars this course
  final bool enrolled; 
  final String time;                                      // <- ADD
  final bool reminderOn;     


  // ← CHANGED: constructor now takes two optional extras in {curly braces}
    const Course(this.code, this.name, this.creditHours, this.day, this.icon,
      {this.time = '', this.reminderOn = false, this.isFavorite = false, this.enrolled = false});
 
  // ← NEW method: make a copy with one difference
  Course copyWith({bool? isFavorite, bool? enrolled,
        String? time, bool? reminderOn}) => Course(

        code, name, creditHours, day, icon,
        time: time  ?? this.time, 
        reminderOn: reminderOn ?? this.reminderOn,
        isFavorite: isFavorite ?? this.isFavorite,
        enrolled: enrolled ?? this.enrolled,
      );
}