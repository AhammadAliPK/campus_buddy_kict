import 'package:flutter/material.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Monday',
    Icons.phone_iphone,
    '2:00 - 3:20 PM',
    'ICT LR 13 LEVEL 2D',
    enrolled: true,
  ),
  Course('CSCI 4320', 'Software Testing', 3, 'Tuesday', Icons.fact_check, '10:00 - 11:20 AM', 'ICT TL-E5-01 LEVEL 5E'),
  Course('CSCI 4341', 'Big Data Analytics', 3, 'Wednesday', Icons.analytics, '3:30 - 4:50 PM', 'ICT LR 14A LEVEL 2D'),
  Course('CSCI 4402', 'Final Year Project II', 4, 'Friday', Icons.school, '11:30 - 12:50 PM', 'ICT LT 1 LEVEL 4D'),
  Course('INFO 4303', 'Technopreneurship', 3, 'Thursday', Icons.business, '11:30 - 12:50 PM', 'ICT LT 1 LEVEL 4D'),
];