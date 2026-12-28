import 'package:flutter/material.dart';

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
    this.icon,
    this.time,
    this.venue, {
    this.instructor,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false,
  });

  Map<String, dynamic> toRow() => {
    'code': code,
    'name': name,
    'credit_hours': creditHours,
    'day': day,
    'icon': icon.codePoint,
    'time': time,
    'venue': venue,
    'instructor': instructor,
    'is_favorite': isFavorite ? 1 : 0,
    'enrolled': enrolled ? 1 : 0,
    'reminder_on': reminderOn ? 1 : 0,
  };

  factory Course.fromRow(Map<String, dynamic> row) => Course(
    row['code'] as String,
    row['name'] as String,
    row['credit_hours'] as int,
    row['day'] as String,
    IconData(row['icon'] as int, fontFamily: 'MaterialIcons'),
    row['time'] as String,
    row['venue'] as String,
    instructor: row['instructor'] as String?,
    isFavorite: row['is_favorite'] == 1,
    enrolled: row['enrolled'] == 1,
    reminderOn: row['reminder_on'] == 1,
  );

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
      time ?? this.time,
      venue ?? this.venue,
      instructor: instructor ?? this.instructor,
      isFavorite: isFavorite ?? this.isFavorite,
      enrolled: enrolled ?? this.enrolled,
      reminderOn: reminderOn ?? this.reminderOn,
    );
  }
}
