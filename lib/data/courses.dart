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
    time: '16:00',
  ),
  Course(
    'CSCI 4340',
    'Machine Learning',
    3,
    'Tuesday',
    Icons.code,
  ),
  Course(
    'CSCI 4312',
    'Blockchain and Application',
    3,
    'Tuesday',
    Icons.code,
  ),
  Course(
    'CSCI 4347',
    'Brain Computational Analysis',
    3,
    'Tuesday',
    Icons.code,
  ),
  Course(
    'CSCI 4310',
    'Introduction to Quantum Computing',
    3,
    'Tuesday',
    Icons.code,
  ),
];