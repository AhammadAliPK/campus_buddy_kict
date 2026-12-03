import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course('CSCI 4311', 'Mobile Application Development', 3,
    'Monday', Icons.phone_iphone, enrolled: true),
  Course('CSCI 1301', 'Object Oriented Programming', 3,
    'Tuesday', Icons.code, enrolled: true),
  Course('CSCI 1302', 'Data Structures and Algorithms', 3,
    'Wednesday', Icons.storage, enrolled: false),
  Course('CSCI 1303', 'Database Systems', 3,
    'Thursday', Icons.storage, enrolled: false),
  Course('CSCI 1304', 'Operating Systems', 3,
    'Friday', Icons.computer, enrolled: false),    
];