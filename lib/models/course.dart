import 'package:flutter/material.dart';

class Course {
  final String code, name, day;
  final int creditHours;
  final IconData icon;
  final bool isFavourite;
  final bool enrolled;
  final String time;
  final bool reminderOn;

  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.icon, {
    this.isFavourite = false,
    this.enrolled = false,
    this.time = '',
    this.reminderOn = false,
  });

  Map<String, Object?> toRow() {
    return {
      'code': code,
      'name': name,
      'creditHours': creditHours,
      'day': day,
      'icon': icon.codePoint,
      'isFavourite': isFavourite ? 1 : 0,
      'enrolled': enrolled ? 1 : 0,
      'time': time,
      'reminderOn': reminderOn ? 1 : 0,
    };
  }

  factory Course.fromRow(Map<String, Object?> row) {
    return Course(
      row['code'] as String,
      row['name'] as String,
      row['creditHours'] as int,
      row['day'] as String,
      IconData(row['icon'] as int, fontFamily: 'MaterialIcons'),
      isFavourite: (row['isFavourite'] as int) == 1,
      enrolled: (row['enrolled'] as int) == 1,
      time: row['time'] as String,
      reminderOn: (row['reminderOn'] as int) == 1,
    );
  }

  Course copyWith({
    String? code,
    String? name,
    int? creditHours,
    String? day,
    IconData? icon,
    bool? isFavourite,
    bool? enrolled,
    String? time,
    bool? reminderOn,
  }) => Course(
    code ?? this.code,
    name ?? this.name,
    creditHours ?? this.creditHours,
    day ?? this.day,
    icon ?? this.icon,
    isFavourite: isFavourite ?? this.isFavourite,
    enrolled: enrolled ?? this.enrolled,
    time: time ?? this.time,
    reminderOn: reminderOn ?? this.reminderOn,
  );
}
