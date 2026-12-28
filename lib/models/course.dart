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
    this.time = '',
    this.venue = '',
    this.instructor,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false,
  });

  static final Map<int, IconData> _knownIcons = {
    Icons.phone_iphone.codePoint: Icons.phone_iphone,
    Icons.code.codePoint: Icons.code,
    Icons.storage.codePoint: Icons.storage,
    Icons.router.codePoint: Icons.router,
    Icons.science.codePoint: Icons.science,
    Icons.auto_stories.codePoint: Icons.auto_stories,
  };

  factory Course.fromRow(Map<String, dynamic> row) {
    final codePoint = row['icon_code'] as int? ?? Icons.auto_stories.codePoint;
    return Course(
      row['code'] as String,
      row['name'] as String,
      row['credit_hours'] as int,
      row['day'] as String,
      _knownIcons[codePoint] ?? Icons.auto_stories,
      time: row['time'] as String? ?? '',
      venue: row['venue'] as String? ?? '',
      instructor: row['instructor'] as String?,
      isFavorite: (row['is_favorite'] as int? ?? 0) == 1,
      enrolled: (row['enrolled'] as int? ?? 0) == 1,
      reminderOn: (row['reminder_on'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toRow() => {
    'code': code,
    'name': name,
    'credit_hours': creditHours,
    'day': day,
    'icon_code': icon.codePoint,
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
    IconData? icon,
    String? time,
    String? venue,
    String? instructor,
    bool clearInstructor = false,
    bool? isFavorite,
    bool? enrolled,
    bool? reminderOn,
  }) => Course(
    code ?? this.code,
    name ?? this.name,
    creditHours ?? this.creditHours,
    day ?? this.day,
    icon ?? this.icon,
    time: time ?? this.time,
    venue: venue ?? this.venue,
    instructor: clearInstructor ? null : (instructor ?? this.instructor),
    isFavorite: isFavorite ?? this.isFavorite,
    enrolled: enrolled ?? this.enrolled,
    reminderOn: reminderOn ?? this.reminderOn,
  );
}
