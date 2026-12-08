import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course('CSCI 4347', 'Brain Computational Analytics', 3,
      'Monday', Icons.phone_iphone),
  Course('CSCI 4311', 'Mobile Application Development', 3,
      'Tuesday', Icons.code,
      enrolled: true),
  Course('CSCI 4331', 'Enterprise Network', 3,
      'Wednesday', Icons.storage),
  Course('INFO 4303', 'Technopreneurship', 3,
      'Thursday', Icons.lightbulb),
  Course('CSCI 4402', 'Final Year Project 2', 4,
      'Friday', Icons.menu_book),
];