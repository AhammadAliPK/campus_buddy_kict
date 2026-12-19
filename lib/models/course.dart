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

  Course copyWith({bool? isFavorite, bool? enrolled, bool? reminderOn}) =>
      Course(
        code,
        name,
        creditHours,
        day,
        icon,
        time,
        venue,
        instructor: instructor,
        isFavorite: isFavorite ?? this.isFavorite,
        enrolled: enrolled ?? this.enrolled,
        reminderOn: reminderOn ?? this.reminderOn,
      );

  static const _icons = {
    'phone_iphone': Icons.phone_iphone,
    'attach_money': Icons.attach_money,
    'security': Icons.security,
    'privacy_tip': Icons.privacy_tip,
    'assignment': Icons.assignment,
    'auto_stories': Icons.auto_stories,
  };

  String get _iconName => _icons.entries
      .firstWhere(
        (e) => e.value == icon,
        orElse: () => const MapEntry('auto_stories', Icons.auto_stories),
      )
      .key;

  factory Course.fromRow(Map<String, dynamic> row) => Course(
    row['code'] as String,
    row['name'] as String,
    row['credit_hours'] as int,
    row['day'] as String,
    _icons[row['icon']] ?? Icons.auto_stories,
    row['time'] as String,
    row['venue'] as String,
    instructor: row['instructor'] as String?,
    isFavorite: row['is_favorite'] == 1,
    enrolled: row['enrolled'] == 1,
    reminderOn: row['reminder_on'] == 1,
  );

  Map<String, dynamic> toRow() => {
    'code': code,
    'name': name,
    'credit_hours': creditHours,
    'day': day,
    'icon': _iconName,
    'time': time,
    'venue': venue,
    'instructor': instructor,
    'is_favorite': isFavorite ? 1 : 0,
    'enrolled': enrolled ? 1 : 0,
    'reminder_on': reminderOn ? 1 : 0,
  };
}
