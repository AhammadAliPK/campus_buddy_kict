
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

final List<Course> sampleCourses = [
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Monday',
    Icons.phone_iphone,
    enrolled: true,
  ),
  Course(
    'CSCI 1301',
    'Object Oriented Programming',
    3,
    'Tuesday',
    Icons.code,
  ),
  Course(
    'CSCI 2302',
    'Database Systems',
    3,
    'Wednesday',
    Icons.storage,
  ),
  Course(
    'CSCI 2301',
    'Data Structures',
    3,
    'Thursday',
    Icons.account_tree,
  ),
  Course(
    'CSCI 2101',
    'Computer Networks',
    3,
    'Friday',
    Icons.wifi,
  ),
];
