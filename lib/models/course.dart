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

  factory Course.fromRow(Map<String, dynamic> row) => Course(
        row['code'] as String,
        row['name'] as String,
        row['credit_hours'] as int,
        row['day'] as String,
        IconData(row['icon_code'] as int, fontFamily: 'MaterialIcons'),
        row['venue'] as String,
        row['instructor'] as String?,
        isFavorite: (row['is_favorite'] as int) == 1,
        enrolled: (row['enrolled'] as int) == 1,
        time: row['time'] as String,
        reminderOn: (row['reminder_on'] as int) == 1,
      );

  Map<String, dynamic> toRow() => {
        'code': code,
        'name': name,
        'day': day,
        'time': time,
        'credit_hours': creditHours,
        'icon_code': icon.codePoint,
        'is_favorite': isFavorite ? 1 : 0,
        'enrolled': enrolled ? 1 : 0,
        'reminder_on': reminderOn ? 1 : 0,
        'venue': venue,
        'instructor': instructor,
      };
}