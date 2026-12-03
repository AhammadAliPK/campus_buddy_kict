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
  Course('CSCI 3211', 'Web Application Development', 3, 'Tuesday', Icons.web),
  Course('CSCI 4401', 'Final Year Project I', 3, 'Monday', Icons.science),
  Course('CSCI 4220', 'Information Security', 3, 'Wednesday', Icons.security),
  Course('CSCI 4340', 'Machine Learning', 3, 'Thursday', Icons.psychology),
  Course('INFO 4321', 'Cloud Computing', 3, 'Wednesday', Icons.cloud),
  Course('UNGS 2290', 'Knowledge and Civilization in Islam', 2, 'Thursday',
      Icons.menu_book),
];
