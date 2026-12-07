import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course('CSCI 4311', 'Mobile Application Development', 3, 'Monday', Icons.phone_iphone, '14:00-15:20', 'LR 13', 'Ahammad Ali', enrolled: true,),
  Course('CSCI 4320', 'Software Testing', 3, 'Tuesday', Icons.code, '10:00-11:20', 'TL-E5-01', 'Dr. Normi Sham', enrolled: false,),
  Course('CSCI 4333', 'Cryptography', 3, 'Wednesday', Icons.language, '11:30-12:50', 'LR 14A', 'Dr. Takumi Sase', enrolled: false,),
  Course('CSCI 4340', 'Machine Learning', 3, 'Thursday', Icons.computer, '08:30-09:50', 'HCI LAB', 'Dr. Amelia Ritahani', enrolled: false,),
  Course('CSCI 4402', 'Final Year Project II', 4, 'Friday', Icons.data_exploration, '11:30-12:50', 'LT 1', 'Dr. Nurul Liyana', enrolled: false,),
];