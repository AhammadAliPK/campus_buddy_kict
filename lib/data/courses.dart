import 'package:flutter/material.dart';

class Course {
  final String code;
  final String title;
  final int credits;
  final String day;
  final IconData icon;
  final bool enrolled;
  final bool favorite;

  const Course(
    this.code,
    this.title,
    this.credits,
    this.day,
    this.icon, {
    this.enrolled = false,
    this.favorite = false,
  });

  Course copyWith({
    bool? enrolled,
    bool? favorite,
  }) {
    return Course(
      code,
      title,
      credits,
      day,
      icon,
      enrolled: enrolled ?? this.enrolled,
      favorite: favorite ?? this.favorite,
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
  ),
  Course(
    'CSCI 4343',
    'Data Science',
    3,
    'Tuesday',
    Icons.analytics,
  ),
  Course(
    'CSCI 4342',
    'Final Year Project',
    3,
    'Wednesday',
    Icons.science,
  ),
];
