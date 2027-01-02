import 'package:flutter/material.dart';

// Week 11: SQLite can't store an IconData, so a course stores its icon's
// name. Every icon is a const here (release builds need const icons).
const Map<String, IconData> courseIcons = {
  'phone_iphone': Icons.phone_iphone,
  'bug_report': Icons.bug_report,
  'architecture': Icons.architecture,
  'lightbulb': Icons.lightbulb,
  'school': Icons.school,
  'restaurant': Icons.restaurant,
  'book': Icons.book,
};

class Course {
  final String code;
  final String name;
  final double creditHours; // double: Cooking Skills is 0.5 CH
  final String day;
  final String time;
  final String venue;
  final IconData icon;
  final String? instructor; // may be missing
  final bool starred;
  final bool enrolled;
  final bool reminderOn; // Week 10: bell on = "class in 15 min" scheduled

  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.time,
    this.venue,
    this.icon, {
    this.instructor,
    this.starred = false,
    this.enrolled = false,
    this.reminderOn = false,
  });

  // Fields are final, so a "change" is a copy with some differences.
  Course copyWith({
    String? name,
    double? creditHours,
    String? day,
    String? time,
    String? venue,
    bool? starred,
    bool? enrolled,
    bool? reminderOn,
  }) => Course(
    code,
    name ?? this.name,
    creditHours ?? this.creditHours,
    day ?? this.day,
    time ?? this.time,
    venue ?? this.venue,
    icon,
    instructor: instructor,
    starred: starred ?? this.starred,
    enrolled: enrolled ?? this.enrolled,
    reminderOn: reminderOn ?? this.reminderOn,
  );

  // ---- Week 11 homework: one course <-> one row of the courses table ----

  String get iconName => courseIcons.entries
      .firstWhere(
        (e) => e.value == icon,
        orElse: () => const MapEntry('book', Icons.book),
      )
      .key;

  /// SQLite has no bool: 1 = true, 0 = false.
  factory Course.fromRow(Map<String, Object?> row) => Course(
    row['code'] as String,
    row['name'] as String,
    (row['credit_hours'] as num).toDouble(),
    row['day'] as String,
    row['time'] as String,
    row['venue'] as String,
    courseIcons[row['icon']] ?? Icons.book,
    instructor: row['instructor'] as String?,
    starred: row['starred'] == 1,
    enrolled: row['enrolled'] == 1,
    reminderOn: row['reminder_on'] == 1,
  );

  /// [position] keeps the user's drag-to-reorder order.
  Map<String, Object?> toRow(int position) => {
    'code': code,
    'name': name,
    'credit_hours': creditHours,
    'day': day,
    'time': time,
    'venue': venue,
    'icon': iconName,
    'instructor': instructor,
    'starred': starred ? 1 : 0,
    'enrolled': enrolled ? 1 : 0,
    'reminder_on': reminderOn ? 1 : 0,
    'position': position,
  };
}
