import 'package:flutter/material.dart';

/// The weekdays a class can meet on — used by the day chips and the forms.
const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

/// Week 11 — the database stores an icon by NAME and we look it up here.
/// (Building an IconData from a saved number breaks release builds.)
const Map<String, IconData> courseIcons = {
  'restaurant': Icons.restaurant,
  'phone_iphone': Icons.phone_iphone,
  'bug_report': Icons.bug_report,
  'lock': Icons.lock,
  'school': Icons.school,
  'auto_stories': Icons.auto_stories, // courses added in the app
};

class Course {
  final String code;
  final String name;
  final double creditHours; // double, because some courses are 0.5 CH
  final List<String> days; // a list, because some classes meet Tue AND Thu
  final IconData icon;
  final String time; // Week 4 homework 1, e.g. '09:00–10:30'
  final String venue; // Week 4 homework 1, e.g. 'LT A'
  final String? instructor; // Week 4 homework 2: the ? means "may be missing"
  final bool isFavorite; // true when the user stars this course
  final bool enrolled; // true when the user enrolls in it
  final bool reminderOn; // Week 10 Step 12 — is the bell on?

  // time and venue must always be given; instructor may be left out
  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.days,
    this.icon, {
    required this.time,
    required this.venue,
    this.instructor,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false, // Week 10 — default off, old calls still compile
  });

  // Week 11 homework — row (Map) -> Course, the same idea as Note.fromRow
  factory Course.fromRow(Map<String, dynamic> row) => Course(
    row['code'] as String,
    row['name'] as String,
    row['credit_hours'] as double,
    (row['days'] as String).split(',').where((d) => d.isNotEmpty).toList(),
    courseIcons[row['icon']] ?? Icons.auto_stories,
    time: row['time'] as String,
    venue: row['venue'] as String,
    instructor: row['instructor'] as String?,
    isFavorite: row['is_favorite'] == 1,
    enrolled: row['enrolled'] == 1,
    reminderOn: row['reminder_on'] == 1,
  );

  // Course -> row (Map)
  Map<String, dynamic> toRow() => {
    'code': code,
    'name': name,
    'credit_hours': creditHours,
    'days': days.join(','),
    'icon': courseIcons.entries
        .firstWhere(
          (e) => e.value == icon,
          orElse: () => const MapEntry('auto_stories', Icons.auto_stories),
        )
        .key,
    'time': time,
    'venue': venue,
    'instructor': instructor,
    'is_favorite': isFavorite ? 1 : 0,
    'enrolled': enrolled ? 1 : 0,
    'reminder_on': reminderOn ? 1 : 0,
  };

  // ['Tuesday', 'Thursday'] -> 'Tue/Thu', used in the row subtitle
  String get shortDays => days.map((d) => d.substring(0, 3)).join('/');

  // make a copy with one difference
  Course copyWith({
    String? code,
    String? name,
    double? creditHours,
    List<String>? days,
    IconData? icon,
    String? time,
    String? venue,
    String? instructor,
    bool? isFavorite,
    bool? enrolled,
    bool? reminderOn,
  }) => Course(
    code ?? this.code,
    name ?? this.name,
    creditHours ?? this.creditHours,
    days ?? this.days,
    icon ?? this.icon,
    time: time ?? this.time,
    venue: venue ?? this.venue,
    instructor: instructor ?? this.instructor,
    isFavorite: isFavorite ?? this.isFavorite,
    enrolled: enrolled ?? this.enrolled,
    reminderOn: reminderOn ?? this.reminderOn,
  );
}

/// 3.0 -> '3', 0.5 -> '0.5', 13.5 -> '13.5'
String formatCh(double ch) =>
    ch == ch.roundToDouble() ? ch.toInt().toString() : ch.toString();

// Week 4 homework 3 (optional): day names -> numbers, for sorting by day
const Map<String, int> dayOrder = {
  'Monday': 1,
  'Tuesday': 2,
  'Wednesday': 3,
  'Thursday': 4,
  'Friday': 5,
  'Saturday': 6,
  'Sunday': 7,
};

// returns a new list sorted by (first) day, then by start time
List<Course> sortedByDay(List<Course> list) {
  int firstDay(Course c) =>
      c.days.isEmpty ? 99 : (dayOrder[c.days.first] ?? 99);
  final copy = List.of(list);
  copy.sort((a, b) {
    final byDay = firstDay(a).compareTo(firstDay(b));
    if (byDay != 0) return byDay;
    return a.time.compareTo(b.time);
  });
  return copy;
}
