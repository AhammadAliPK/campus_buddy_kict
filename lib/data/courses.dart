import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course('CSCI 4311', 'Mobile Application Development', 3,
      'Monday', Icons.phone_iphone,
      enrolled: true, // Week 9: starts enrolled, to test the swipe dialog
      time: '14:00'), // Week 10: class time for the bell
  Course('CSCI 1301', 'Software Testing', 3,
      'Tuesday', Icons.code),
  Course('CSCI 4010', 'Cryptography', 3,
      'Wednesday', Icons.storage),
  Course('CSCI 4020', 'Data Structures', 3,
      'Thursday', Icons.calculate),
  Course('CSCI 4030', 'Mathematics', 3,
      'Monday', Icons.menu_book),
];