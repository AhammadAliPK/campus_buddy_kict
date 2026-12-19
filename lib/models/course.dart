import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final String time; // e.g. '09:00–10:30'
  final String venue; // e.g. 'LT A'
  final IconData icon;
  final String? instructor; // may be missing
  final bool isFavorite; // ← NEW: true when the user stars this course
  final bool enrolled; // ← NEW: true when the user enrolls in it
  // Week 10 Step 12: `time` already exists above (since Week 5), so only
  // the reminder flag is new — a second `time` field would not compile
  final bool reminderOn; // <- ADD: the bell on the course row

  // ← CHANGED: optional extras in {curly braces}
  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.time,
    this.venue,
    this.icon, {
    this.instructor,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false, // <- ADD
  });

  // ← NEW method: make a copy with one difference
  Course copyWith({
    bool? isFavorite,
    bool? enrolled,
    String? time, // <- ADD
    bool? reminderOn, // <- ADD
  }) => Course(
    code,
    name,
    creditHours,
    day,
    time ?? this.time, // <- UPDATE
    venue,
    icon,
    instructor: instructor,
    isFavorite: isFavorite ?? this.isFavorite,
    enrolled: enrolled ?? this.enrolled,
    reminderOn: reminderOn ?? this.reminderOn, // <- ADD
  );

  // ---- ← NEW (Week 11 homework 1): to and from a `courses` table row ----

  /// Day name -> DateTime's weekday number (monday = 1 ... sunday = 7).
  /// Used to sort by day and to find the next class.
  static const weekdays = {
    'Monday': DateTime.monday,
    'Tuesday': DateTime.tuesday,
    'Wednesday': DateTime.wednesday,
    'Thursday': DateTime.thursday,
    'Friday': DateTime.friday,
    'Saturday': DateTime.saturday,
    'Sunday': DateTime.sunday,
  };

  /// Icons are saved by NAME. Rebuilding one from a saved number
  /// (IconData(codePoint)) would break Flutter's icon shrinking in release
  /// builds, so every icon a course can have is listed here.
  static const _icons = <String, IconData>{
    'phone_iphone': Icons.phone_iphone,
    'science': Icons.science,
    'bug_report': Icons.bug_report,
    'money': Icons.money,
    'egg': Icons.egg,
    'book': Icons.book,
    'auto_stories': Icons.auto_stories, // the Add popup's icon
  };

  String get _iconName => _icons.entries
      .firstWhere((e) => e.value == icon, orElse: () => _icons.entries.first)
      .key;

  /// SQLite has no bool: flags are stored as 0 / 1.
  Map<String, Object?> toRow(int position) => {
    'code': code,
    'name': name,
    'credit_hours': creditHours,
    'day': day,
    'time': time,
    'venue': venue,
    'icon': _iconName,
    'instructor': instructor, // null stays NULL
    'is_favorite': isFavorite ? 1 : 0,
    'enrolled': enrolled ? 1 : 0,
    'reminder_on': reminderOn ? 1 : 0,
    'position': position, // your Week 9 drag order
  };

  factory Course.fromRow(Map<String, Object?> r) => Course(
    r['code'] as String,
    r['name'] as String,
    r['credit_hours'] as int,
    r['day'] as String,
    r['time'] as String,
    r['venue'] as String,
    _icons[r['icon']] ?? Icons.book,
    instructor: r['instructor'] as String?,
    isFavorite: r['is_favorite'] == 1,
    enrolled: r['enrolled'] == 1,
    reminderOn: r['reminder_on'] == 1,
  );
}
