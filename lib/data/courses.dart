import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course('CSCI 4311', 'Mobile Application Development', 3,
      'Monday', Icons.phone_iphone, enrolled: true, time: '14:00'),
  Course('CSCI 1301', 'Object Oriented Programming', 3,
      'Tuesday', Icons.code),
  Course('CSCI 2104', 'Data Structures & Algorithms', 3,
      'Wednesday', Icons.account_tree),
  Course('CSCI 3301', 'Software Engineering', 3,
      'Thursday', Icons.engineering),
  Course('INFO 2301', 'Database Systems', 3,
      'Friday', Icons.storage),
];
