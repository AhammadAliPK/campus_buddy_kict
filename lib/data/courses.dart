import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course('CSCI 4311', 'Mobile Application Development', 3, 'Monday', Icons.phone_iphone,
      enrolled: true, time: '14:00'),
  Course('CSCI 4321', 'Project Management In Software Engineering', 3, 'Tuesday', Icons.code,
      time: '10:00'),
  Course('CSCI 4332', 'Digital Evidence Forensics', 3, 'Wednesday', Icons.storage,
      time: '11:30'),
  Course('CSCI 4402', 'Final Year Project II', 3, 'Thursday', Icons.computer,
      time: '09:00'),
  Course('SCSH 3164', 'Usrah In Action 2', 2, 'Friday', Icons.book,
      time: '08:30'),
];