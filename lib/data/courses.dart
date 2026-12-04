import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course('CSCI 4311', 'Mobile Application Development', 3, 'Tuesday', '3.30-4.50','LR 13','Dr. Ahmad', Icons.phone_iphone, enrolled: true),
  Course('CSCI 4334', 'Network System Administration', 3, 'Tuesday','2.00-3.30','CISCO Lab 2','Dr. Adamu', Icons.code),
  Course('INFO 4304', 'ICT and Islam', 3, 'Tuesday','10.00-11.30','CITA 2B','Dr. Nur Leyni', Icons.storage),
  Course('CSCI 4312', 'Blockchain', 3, 'Tuesday','11.30-12.50','TL-04','Prof. Dr. Norbik Bashah', Icons.dns),
  Course('CSCI 4402', 'Final Year Project 2', 3, 'Friday','11.30-12.50','ICT LT 1 LEVEL 4D', 'Dr. Ahmad Anwar', Icons.calculate),
];