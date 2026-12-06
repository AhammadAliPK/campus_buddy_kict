
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course(
    'CCCK 1010',
    'Cooking Skills',
    2,
    'Tuesday',
    Icons.restaurant,
    '17:00 - 19:00',
    'Cooking Room Wadibudi',
    'Basaruddin Adam',
  ),
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Tuesday & Thursday',
    Icons.phone_iphone,
    '14:00 - 15:20',
    'ICT LR 13 Level 2D',
    'Poyilikandiyil Ahammad Ali',
    enrolled: true,
  ),
  Course(
    'CSCI 4320',
    'Software Testing',
    3,
    'Tuesday & Thursday',
    Icons.bug_report,
    '10:00 - 11:20',
    'ICT TL-E5-01 Level 5E',
    'Normi Sham Bt. Awang Abu Bakar',
  ),
  Course(
    'CSCI 4333',
    'Cryptography',
    3,
    'Tuesday & Thursday',
    Icons.lock,
    '11:30 - 12:50',
    'ICT LR 14A Level 2D',
    'Takumi Sase',
  ),
  Course(
    'CSCI 4402',
    'Final Year Project II',
    4,
    'Friday',
    Icons.school,
    '11:30 - 12:50',
    'ICT LT 1 Level 4D',
    'Ahmad Anwar Bin Zainuddin',
  ),
];