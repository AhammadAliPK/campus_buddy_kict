
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Monday',
    Icons.phone_iphone,
    enrolled: true,
  ),
  Course(
    'CSCI 4300',
    'Computation and Complexity',
    3,
    'Tuesday',
    Icons.code,
  ),
  Course(
    'CSCI 4340',
    'Machine Learning',
    3,
    'Wednesday',
    Icons.memory,
  ),
  Course(
    'CSCI 4320',
    'Computer Graphics',
    3,
    'Thursday',
    Icons.graphic_eq,
  ),
  Course(
    'CSCI 4330',
    'Database Systems',
    3,
    'Friday',
    Icons.storage,
  ),
];
