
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
    time: '09:20',
  ),
  Course(
    'CSCI 1301',
    'Object Oriented Programming',
    3,
    'Tuesday',
    Icons.code,
  ),
  Course(
    'CSCI 4300',
    'COMPUTATION AND COMPLEXITY',
    3,
    'Monday',
    Icons.computer,
  ),
  Course(
    'CSCI 4334',
    'NETWORK AND SYSTEMS ADMINISTRATION',
    3,
    'Tuesday',
    Icons.network_check,
  ),
  Course(
    'SCSH 3164',
    'USRAH IN ACTION II',
    1,
    'Wednesday',
    Icons.groups,
  ),
];
