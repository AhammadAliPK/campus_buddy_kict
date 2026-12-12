import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

class ReminderHelper {
  // Week 10 In-class Exercise: Weekday correctness
  //
  // Example 1:
  // Now: Monday, 8:00 AM
  // Class: Monday, 9:00 AM
  // Expected reminder: Monday, 8:45 AM
  //
  // Example 2:
  // Now: Monday, 10:00 AM
  // Class: Monday, 9:00 AM
  // Expected reminder: Next Monday, 8:45 AM
  //
  // Example 3:
  // Now: Monday, 10:00 AM
  // Class: Wednesday, 11:00 AM
  // Expected reminder: Wednesday, 10:45 AM

  static DateTime nextReminder(String day, TimeOfDay classTime) {
    const weekdays = {
      'monday': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'friday': DateTime.friday,
      'saturday': DateTime.saturday,
      'sunday': DateTime.sunday,
    };

    final targetDay = weekdays[day.trim().toLowerCase()];

    if (targetDay == null) {
      throw ArgumentError('Invalid class day: $day');
    }

    final now = tz.TZDateTime.now(tz.local);

    final daysUntilClass = (targetDay - now.weekday + 7) % 7;

    var nextClass = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day + daysUntilClass,
      classTime.hour,
      classTime.minute,
    );

    var reminderTime = nextClass.subtract(const Duration(minutes: 15));

    if (!reminderTime.isAfter(now)) {
      nextClass = nextClass.add(const Duration(days: 7));

      reminderTime = nextClass.subtract(const Duration(minutes: 15));
    }

    return reminderTime;
  }
}
