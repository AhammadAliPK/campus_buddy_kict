import 'package:material_ui/material_ui.dart';

class Course {
  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final String lecturer;
  final String time;
  final String venue;
  final bool isFavorite;
  final bool enrolled;
  // 24-hour time used by the reminder scheduler, e.g. 15:30.
  final String reminderTime;
  final bool reminderOn;

  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.icon, {
    this.lecturer = 'Not specified',
    this.time = 'Not specified',
    this.venue = 'Not specified',
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderTime = '',
    this.reminderOn = false,
  });

  Course copyWith({
    String? lecturer,
    String? time,
    String? venue,
    bool? isFavorite,
    bool? enrolled,
    String? reminderTime,
    bool? reminderOn,
  }) {
    return Course(
      code,
      name,
      creditHours,
      day,
      icon,
      lecturer: lecturer ?? this.lecturer,
      time: time ?? this.time,
      venue: venue ?? this.venue,
      isFavorite: isFavorite ?? this.isFavorite,
      enrolled: enrolled ?? this.enrolled,
      reminderTime: reminderTime ?? this.reminderTime,
      reminderOn: reminderOn ?? this.reminderOn,
    );
  }
}
