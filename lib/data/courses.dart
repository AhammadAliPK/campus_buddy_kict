import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Thursday',
    Icons.phone_iphone,
    enrolled: true, // CSCI 4311 is enrolled, so swiping it asks first.
    time: '16:07',
  ),
  Course('CSCI 1301', 'Object Oriented Programming', 3, 'Tuesday', Icons.code),
  // ... your courses here
];
