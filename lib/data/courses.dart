import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Monday',
    Icons.phone_iphone,
    enrolled: true, // ← add this line
    time: '14:00', // <- ADD
  ),
  Course('CSCI 1301', 'Object Oriented Programming', 3,
      'Tuesday', Icons.code),
  Course('CSCI 2302', 'Database Systems', 3, 'Wednesday', Icons.storage),
  Course('CSCI 3303', 'Computer Networks', 3, 'Thursday', Icons.lan),
  Course('CSCI 3305', 'Software Engineering', 3, 'Friday', Icons.engineering),
];
