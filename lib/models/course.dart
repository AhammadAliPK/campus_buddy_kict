import 'package:flutter/material.dart';
const Map<String, IconData> courseIcons = {
  'phone': Icons.phone_iphone,
  'bug': Icons.bug_report,
  'engineering': Icons.engineering,
  'healing': Icons.healing,
  'assignment': Icons.assignment,
  'book': Icons.auto_stories,
};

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
    this.venue,
    this.instructor, {
    this.isFavorite = false,
    this.enrolled = false,
    this.time = '',
    this.reminderOn = false,
  });

  factory Course.fromRow(Map<String, dynamic> row) => Course(
    row['code'] as String,
    row['name'] as String,
    row['credit_hours'] as int,
    row['day'] as String,
    courseIcons[row['icon']] ?? Icons.auto_stories,
    row['venue'] as String,
    row['instructor'] as String?,
    time: row['time'] as String,
    isFavorite: row['is_favorite'] == 1,
    enrolled: row['enrolled'] == 1,
    reminderOn: row['reminder_on'] == 1,
  );

  Map<String, dynamic> toRow() => {
    'code': code,
    'name': name,
    'day': day,
    'time': time,
    'credit_hours': creditHours,
    'venue': venue,
    'instructor': instructor,
    'icon': courseIcons.entries
        .firstWhere(
          (e) => e.value == icon,
          orElse: () => const MapEntry('book', Icons.auto_stories),
        )
        .key,
    'is_favorite': isFavorite ? 1 : 0,
    'enrolled': enrolled ? 1 : 0,
    'reminder_on': reminderOn ? 1 : 0,
  };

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
      venue ?? this.venue,
      instructor ?? this.instructor,
      isFavorite: isFavorite ?? this.isFavorite,
      enrolled: enrolled ?? this.enrolled,
      time: time ?? this.time,
      reminderOn: reminderOn ?? this.reminderOn,
    );
  }
}
