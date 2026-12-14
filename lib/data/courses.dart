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
    'CSCI 1301',
    'Object Oriented Programming',
    3,
    'Tuesday',
    Icons.code,
  ),
  Course(
    'CSCI 3300',
    'Network Security',
    3,
    'Wednesday',
    Icons.security,
  ),
  Course(
    'INFO 4301',
    'Web3 & Smart Contracts',
    3,
    'Thursday',
    Icons.token,
  ),
  Course(
    'CSCI 2300',
    'Formal Languages & Automata',
    3,
    'Friday',
    Icons.functions,
  ),
];