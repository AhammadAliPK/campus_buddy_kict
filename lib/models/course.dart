import 'package:flutter/material.dart';

class Course {
  final String code;
  final String title;
  final int credits;
  final String day;
  final IconData icon;
  final bool enrolled;
  final bool favorite;
  final String time;
  final bool reminderOn;

  const Course(
    this.code,
    this.title,
    this.credits,
    this.day,
    this.icon, {
    this.enrolled = false,
    this.favorite = false,
    this.time = '',
    this.reminderOn = false,
  });

  Course copyWith({
    bool? enrolled,
    bool? favorite,
    String? time,
    bool? reminderOn,
  }) {
    return Course(
      code,
      title,
      credits,
      day,
      icon,
      enrolled: enrolled ?? this.enrolled,
      favorite: favorite ?? this.favorite,
      time: time ?? this.time,
      reminderOn: reminderOn ?? this.reminderOn,
    );
  }
}

const List<Course> sampleCourses = [
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Monday',
    Icons.phone_iphone,
    enrolled: true,
    time: '08:30',
  ),
  Course(
    'CSCI 4343',
    'Data Science',
    3,
    'Tuesday',
    Icons.analytics,
    time: '10:00',
  ),
  Course(
    'CSCI 4342',
    'Final Year Project',
    3,
    'Wednesday',
    Icons.science,
    time: '14:00',
  ),
];
