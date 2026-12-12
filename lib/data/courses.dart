// Muhammad Naqib bin Rosli · 2310795
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

// TODO: change the times to your real timetable
const List<Course> sampleCourses = [
  Course('CSCI 4311', 'Mobile Application Development', 3,
      'Monday', Icons.phone_iphone,
      enrolled: true, time: '14:00'),
  Course('CSCI 1301', 'Object Oriented Programming', 3,
      'Tuesday', Icons.code,
      time: '10:00'),
  Course('INFO 2302', 'Database Systems', 3,
      'Wednesday', Icons.storage,
      time: '08:30'),
  Course('CCAC 1002', 'Usrah in Action', 1,
      'Thursday', Icons.group,
      time: '17:00'),
  Course('LE 4000', 'English for Academic Writing', 2,
      'Friday', Icons.menu_book,
      time: '11:00'),
];