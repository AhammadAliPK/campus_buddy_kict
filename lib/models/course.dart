import 'package:flutter/material.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final bool enrolled;
  final String time;
  final bool reminderOn;
  final bool starred;

  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.icon, {
    this.enrolled = false,
    this.time = '',
    this.reminderOn = false,
    this.starred = false,
  });

  Course copyWith({
    bool? enrolled,
    String? time,
    bool? reminderOn,
    bool? starred,
  }) => Course(
    code,
    name,
    creditHours,
    day,
    icon,
    enrolled: enrolled ?? this.enrolled,
    time: time ?? this.time,
    reminderOn: reminderOn ?? this.reminderOn,
    starred: starred ?? this.starred,
  );

  factory Course.fromRow(Map<String, dynamic> row) => Course(
    row['code'] as String,
    row['name'] as String,
    row['credit_hours'] as int,
    row['day'] as String,
    _iconFromCode(row['icon_code'] as int),
    enrolled: (row['enrolled'] as int) == 1,
    time: (row['time'] as String?) ?? '',
    reminderOn: (row['reminder_on'] as int) == 1,
    starred: ((row['starred'] as int?) ?? 0) == 1,
  );

  Map<String, dynamic> toRow() => {
    'code': code,
    'name': name,
    'credit_hours': creditHours,
    'day': day,
    'icon_code': icon.codePoint,
    'enrolled': enrolled ? 1 : 0,
    'time': time,
    'reminder_on': reminderOn ? 1 : 0,
    'starred': starred ? 1 : 0,
  };

  static IconData _iconFromCode(int codePoint) {
    final knownIcons = <int, IconData>{
      Icons.phone_iphone.codePoint: Icons.phone_iphone,
      Icons.analytics.codePoint: Icons.analytics,
      Icons.security.codePoint: Icons.security,
      Icons.web.codePoint: Icons.web,
      Icons.lightbulb.codePoint: Icons.lightbulb,
      Icons.book.codePoint: Icons.book,
      Icons.code.codePoint: Icons.code,
      Icons.computer.codePoint: Icons.computer,
    };
    return knownIcons[codePoint] ?? Icons.book;
  }
}
