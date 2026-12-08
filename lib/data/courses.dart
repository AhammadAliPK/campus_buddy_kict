import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course('CSCI 4311', 'Mobile Application Development', 3, 'T-TH', '02.00-15.20', 'LR13 LvL2D', Icons.phone_iphone,
    enrolled: true, // ← Week 9: enrolled by hand to test the confirm dialog
  ),
  Course('CSCI 4347', 'Brain Computational Analytics', 3, 'M-W', '11.30-12.50', 'Cyber Range E4-04', Icons.bolt),
  Course('CSCI 4402', 'Final Year Project 2', 4, 'FRI', '11.30-12.50', 'LT1 LvL4D', Icons.computer),
  Course('INFO 4304', 'ICT & Islam', 3, 'T-TH', '10-11.20', 'CITA Resource Room LvL2B', Icons.sunny),
  Course('CCSB 2010', 'Swimming Skills', 1, 'WED', '20.00-22.00', 'MSC Swimming Pool', Icons.water),
];