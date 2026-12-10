import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course('CSCI 4311', 'Mobile Application Development', 3,
    'Monday', Icons.phone_iphone),
  Course('CSCI 1301', 'Object Oriented Programming', 3,
    'Tuesday', Icons.code),
  Course('CSCI 1302', 'Data Structures and Algorithms', 3,
    'Wednesday', Icons.storage),
  Course('CSCI 1303', 'Database Systems', 3,
    'Thursday', Icons.storage),
  Course('CSCI 1304', 'Operating Systems', 3,
    'Friday', Icons.computer),
  Course('CSCI 1305', 'Computer Networks', 3,
    'Monday', Icons.network_wifi),
  Course('CSCI 1306', 'Software Engineering', 3,
    'Tuesday', Icons.engineering),
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Monday',
    Icons.phone_iphone,
    enrolled: true,
    time: '14:00',  
  ),
];