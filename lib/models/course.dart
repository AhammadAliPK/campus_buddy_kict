import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final String? instructor;
  final String venue;

  final bool isFavorite;
  final bool enrolled;
  final String time;
  final bool reminderOn;

 const Course(
  this.code,
  this.name,
  this.creditHours,
  this.day,
  this.icon,
  this.instructor,
  this.venue, {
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
}) => Course(
  code,
  name,
  creditHours,
  day,
  icon,
  instructor,
  venue,
  time: time ?? this.time,
  isFavorite: isFavorite ?? this.isFavorite,
  enrolled: enrolled ?? this.enrolled,
  reminderOn: reminderOn ?? this.reminderOn,
);
}
