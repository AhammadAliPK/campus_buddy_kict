import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';
const List<Course> sampleCourses = [
Course('CSCI 4311', 'Mobile Application Development', 3,
['Tuesday', 'Thursday'], Icons.phone_iphone, '3:30 PM - 4:50 PM', 'LR12', 'Sir Ahammad',
enrolled: true), // <- ADD
Course('CSCI 4300', 'Computation and Complexity', 3,
['Monday', 'Wednesday'], Icons.code, '10:00 AM - 11:20 AM', 'BL15', 'Dr. Rahman'),
Course('CSCI 4402', 'Final Year Project II', 4,
['Friday'], Icons.phone_iphone, '2:00 PM - 4:00 PM', 'CR10', 'Prof. Khan'),
Course('INFO 4304', 'ICT and Islam', 3,
['Tuesday', 'Thursday'], Icons.code, '1:00 PM - 2:20 PM', 'SL20', 'Dr. Islam'),
Course('SCSH 3164', 'Usrah in Action 2', 1,
['Tuesday'], Icons.phone_iphone, '9:00 AM - 10:00 AM', 'BL10', 'Ms. Rahman'),
Course('UNGS 2380', 'Ethics and Fiqh', 3,
['Monday', 'Wednesday'], Icons.code, '3:00 PM - 4:20 PM', 'SL15', 'Dr. Ahmed'),
];