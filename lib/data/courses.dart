import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course('CSCI 4300', 'COMPUTATION AND COMPLEXITY', 3, 'Monday', '1000 - 1120', 'ICT TEACH LAB 9 TL-D4-03', Icons.computer),
  Course('CSCI 4311', 'MOBILE APPLICATION DEVELOPMENT', 3, 'Tuesday', '1530 - 1650', 'ICT LR 13 LEVEL 2D', Icons.phone_iphone, enrolled: true),
  Course('CSCI 4334', 'NETWORK AND SYSTEMS ADMINISTRATION', 3, 'Tuesday', '1400 - 1520', 'ICT CISCO LAB2', Icons.admin_panel_settings),
  Course('CSCI 4341', 'BIG DATA ANALYTICS', 3, 'Monday', '1530 - 1650', 'ICT LR 14A LEVEL 2D', Icons.dataset),
];