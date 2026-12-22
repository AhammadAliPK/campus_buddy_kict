import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final List<String> days;
  final String time;
  final String venue;
  final IconData icon;
  final bool isFavourite;
  final bool enrolled;
  final String startTime; // 'HH:mm' for reminders; `time` above is display text
  final bool reminderOn;
  final String? instructor;
  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.days,
    this.time,
    this.venue,
    this.icon, {
    this.instructor,
    this.isFavourite = false,
    this.enrolled = false,
    this.startTime = '',
    this.reminderOn = false, 
  });
  Course copyWith({
    String? name,
    int? creditHours,
    String? time,
    String? venue,
    String? instructor,
    // null instructor means "keep", so this flag is needed to go back to TBA
    bool clearInstructor = false,
    bool? isFavourite,
    bool? enrolled,
    String? startTime,
    bool? reminderOn,
  }) => Course(
    code,
    name ?? this.name,
    creditHours ?? this.creditHours,
    days,
    time ?? this.time,
    venue ?? this.venue,
    icon,
    instructor: clearInstructor ? null : (instructor ?? this.instructor),
    isFavourite: isFavourite ?? this.isFavourite,
    enrolled: enrolled ?? this.enrolled,
    startTime: startTime ?? this.startTime,
    reminderOn: reminderOn ?? this.reminderOn,
  );

  // Icons stored by codePoint, mapped back to const Icons so release builds
  // can still tree-shake the icon font. Add new course icons here.
  static const _icons = [
    Icons.phone_iphone,
    Icons.bug_report,
    Icons.lan,
    Icons.school,
    Icons.auto_stories,
  ];

  factory Course.fromRow(Map<String, Object?> row) => Course(
    row['code'] as String,
    row['name'] as String,
    row['credit_hours'] as int,
    (row['days'] as String).split(','),
    row['time'] as String,
    row['venue'] as String,
    _icons.firstWhere(
      (i) => i.codePoint == row['icon'],
      orElse: () => Icons.auto_stories,
    ),
    instructor: row['instructor'] as String?,
    isFavourite: row['is_favourite'] == 1,
    enrolled: row['enrolled'] == 1,
    startTime: row['start_time'] as String,
    reminderOn: row['reminder_on'] == 1,
  );

  Map<String, Object?> toRow() => {
    'code': code,
    'name': name,
    'credit_hours': creditHours,
    'days': days.join(','),
    'time': time,
    'venue': venue,
    'icon': icon.codePoint,
    'instructor': instructor,
    'is_favourite': isFavourite ? 1 : 0,
    'enrolled': enrolled ? 1 : 0,
    'start_time': startTime,
    'reminder_on': reminderOn ? 1 : 0,
  };
}
