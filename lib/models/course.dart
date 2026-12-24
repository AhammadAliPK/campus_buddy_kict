import 'package:material_ui/material_ui.dart';

class Course {
  const Course(
    this.code,
    this.name,
    this.creditHours,
    this.day,
    this.icon,
    this.time, 
    this.room, {
    this.instructor,
    this.isFavorite = false,
    this.enrolled = false,
    this.reminderOn = false, 
  });

  final String code;
  final String name;
  final int creditHours;
  final String day;
  final IconData icon;
  final String time;
  final String room;
  final String? instructor;
  final bool isFavorite;
  final bool enrolled;
  final bool reminderOn; 

  Course copyWith({
    String? code,
    String? name,
    int? creditHours,
    String? day,
    IconData? icon,
    String? time,
    String? room,
    String? instructor,
    bool? isFavorite,
    bool? enrolled,
    bool? reminderOn, 
  }) {
    return Course(
      code ?? this.code,
      name ?? this.name,
      creditHours ?? this.creditHours,
      day ?? this.day,
      icon ?? this.icon,
      time ?? this.time,
      room ?? this.room,
      instructor: instructor ?? this.instructor,
      isFavorite: isFavorite ?? this.isFavorite,
      enrolled: enrolled ?? this.enrolled,
      reminderOn: reminderOn ?? this.reminderOn, 
    );
  }
}