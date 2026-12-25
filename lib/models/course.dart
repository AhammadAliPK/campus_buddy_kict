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
    this.icon, {
    this.time = 'TBA',
    this.venue = 'TBA',
    this.instructor,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false,
  });

  // Use constant icons so Flutter can remove unused icons in release builds.
  static const _savedIcons = [
    Icons.phone_iphone,
    Icons.computer_rounded,
    Icons.bar_chart_rounded,
    Icons.code,
    Icons.sports_soccer_rounded,
    Icons.auto_stories,
  ];

  factory Course.fromRow(Map<String, Object?> row) => Course(
    row['code'] as String,
    row['name'] as String,
    row['credit_hours'] as int,
    row['day'] as String,
    _savedIcons.firstWhere(
      (icon) => icon.codePoint == row['icon'],
      orElse: () => Icons.auto_stories,
    ),
    time: row['time'] as String,
    venue: row['venue'] as String,
    instructor: row['instructor'] as String?,
    isFavorite: row['is_favorite'] == 1,
    enrolled: row['enrolled'] == 1,
    reminderOn: row['reminder_on'] == 1,
  );

  Map<String, Object?> toRow() => {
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

  Course copyWith({
    String? code,
    String? name,
    int? creditHours,
    String? day,
    bool? isFavorite,
    bool? enrolled,
    bool? reminderOn,
  }) => Course(
    code ?? this.code,
    name ?? this.name,
    creditHours ?? this.creditHours,
    day ?? this.day,
    icon,
    time: time,
    venue: venue,
    instructor: instructor,
    isFavorite: isFavorite ?? this.isFavorite,
    enrolled: enrolled ?? this.enrolled,
    reminderOn: reminderOn ?? this.reminderOn,
  );
}
