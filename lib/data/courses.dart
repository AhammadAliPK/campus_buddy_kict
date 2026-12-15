import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

final List<Course> sampleCourses = [
  const Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Monday',
    Icons.phone_iphone,
    enrolled: true,
    time: '11:52',
  ),
  const Course('CSCI 4343', 'Data Science', 3, 'Tuesday', Icons.analytics),
  const Course(
    'CSCI 3302',
    'Network Security',
    3,
    'Monday',
    Icons.security,
    time: '14:00',
  ),
  const Course('INFO 3305', 'Web Technologies', 3, 'Friday', Icons.web),
  const Course('UNGS 2011', 'Creative Thinking', 2, 'Tuesday', Icons.lightbulb),
];
