import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

final Map<String, int> dayOrder = {
  'Monday': 1,
  'Tuesday': 2,
  'Wednesday': 3,
  'Thursday': 4,
  'Friday': 5,
  'Saturday': 6,
  'Sunday': 7,
};

const List<Course> sampleCourses = [
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Tuesday',
    Icons.phone_iphone,
    'ICT LR 13 LVL 2D',
    'POYILIKANDIYIL AHAMMAD ALI',
    time: '14:00',
    enrolled: true,
  ),
  Course(
    'CSCI 4320',
    'Software Testing',
    3,
    'Tuesday',
    Icons.bug_report,
    'TL-E5-01',
    'NORMI SHAM BT. AWANG ABU BAKAR',
    time: '11:30',
  ),
  Course(
    'CSCI 4340',
    'Machine Learning',
    3,
    'Thursday',
    Icons.engineering,
    'ICT TL 4',
    'AMIR AATIEFF BIN AMIR HUSSIN',
    time: '08:30',
  ),
  Course(
    'CCFA 2010',
    'First Aid Skills',
    1,
    'Wednesday',
    Icons.healing,
    'KENMS 3.10',
    'NURUL KHALIESAH BT. ISHAK',
    time: '20:00',
  ),
  Course(
    'CSCI 4402',
    'Final Year Project II',
    3,
    'Friday',
    Icons.assignment,
    'ICT LT1 LVL 4D',
    'AHMAD ANWAR BIN ZAINUDDIN',
    time: '11:30',
  ),
];
