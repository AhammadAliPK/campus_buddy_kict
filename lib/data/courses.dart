import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

const List<Course> sampleCourses = [
  Course(
    'CSCI 4311',
    'Mobile Application Development',
    3,
    'Tue & Thu',
    Icons.phone_iphone,
    lecturer: 'Poyilikandiyil Ahammad Ali',
    time: '3:30 PM – 4:50 PM',
    venue: 'ICT LR 13, Level 2D',
    enrolled: true, // Week 9: enrolled course for confirmation testing.
  ),
  Course(
    'CSCI 4342',
    'Natural Language Processing',
    3,
    'Tue & Thu',
    Icons.psychology,
    lecturer: 'Suriani bt. Sulaiman',
    time: '2:00 PM – 3:20 PM',
    venue: 'ICT TL-D4-04, Level 4D',
  ),
  Course(
    'CSCI 4343',
    'Data Science',
    3,
    'Tue & Thu',
    Icons.analytics,
    lecturer: 'Raini binti Hassan',
  ),
  Course(
    'CSCI 4402',
    'Final Year Project II',
    4,
    'Friday',
    Icons.computer,
    lecturer: 'Ahmad Anwar bin Zainuddin',
    time: '11:30 AM – 12:50 PM',
    venue: 'ICT LT 1, Level 4D',
  ),
  Course(
    'INFO 4303',
    'Technopreneurship',
    3,
    'Tue & Thu',
    Icons.lightbulb_outline,
    lecturer: 'Mohamad Akhtar bin Ahmad Zainudin',
    time: '11:30 AM – 12:50 PM',
    venue: 'ICT TL-E4-02, Level 4E',
  ),
  Course(
    'SCSH 3164',
    'Usrah in Action 2',
    1,
    'Tuesday',
    Icons.groups,
    lecturer: 'Norzalifa binti Zainal Abidin',
    time: '5:30 PM – 6:30 PM',
  ),
];
