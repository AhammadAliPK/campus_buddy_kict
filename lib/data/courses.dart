import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Monday',
    Icons.phone_iphone,
    time: '08:30-10:00',
    venue: 'Lab 4',
    instructor: 'Dr. Ahammad Ali',
  ),
  Course(
    'CSCI 1301',
    'Object Oriented Programming',
    3,
    'Tuesday',
    Icons.code,
    time: '10:00-11:30',
    venue: 'LT A',
    instructor: 'Dr. Nurul Huda',
  ),
  Course(
    'CSCI 3302',
    'Database Programming',
    3,
    'Wednesday',
    Icons.storage,
    time: '14:00-15:30',
    venue: 'Lab 2',
    instructor: null, // Displays as TBA
  ),
  Course(
    'CSCI 3304',
    'Computer Networking',
    3,
    'Thursday',
    Icons.router,
    time: '09:00-10:30',
    venue: 'LT B',
    instructor: 'Prof. Ahmad',
  ),
  Course(
    'INFO 4305',
    'Final Year Project',
    3,
    'Friday',
    Icons.science,
    time: '10:00-11:30',
    venue: 'KICT Level 3',
  ),
];