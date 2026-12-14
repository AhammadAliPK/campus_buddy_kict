import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Tuesday',
    Icons.phone_iphone,
    'ICT LR 13 LEVEL 2D', 
    'POYILIKANDIYIL AHAMMAD ALI',
    time: '14:00',
    enrolled: true,
  ),
  Course(
    'CSCI 4320', 
    'Software Testing', 
    3, 
    'Tuesday', 
    Icons.code,
    'NO VENUE YET',
    'NORMI SHAM BT. AWANG ABU BAKAR'
  ),
  Course(
    'CSCI 4402', 
    'Final Year Project 2', 
    3, 
    'Friday', 
    Icons.code,
    'ICT LT 1 LEVEL 4D',
    'AHMAD ANUAR BIN ZAINUDDIN'
  ),
  Course(
    'CSCI 4341', 
    'Big Data Analytics', 
    3, 
    'Monday', 
    Icons.code,
    'ICT LR 14 LEVEL 2D',
    'SHARYAR WANI'
  ),
  Course('SCSH 3164', 
    'Usrah In Action 2',
    1, 
    'Friday', 
    Icons.code,
    'NO VENUE YET',
    'USMAN JAAFER'
  ),
];
