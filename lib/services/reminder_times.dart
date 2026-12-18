import 'package:timezone/timezone.dart' as tz;

class ReminderTimes {
  static const weekdays = {
    'monday': DateTime.monday,
    'tuesday': DateTime.tuesday,
    'wednesday': DateTime.wednesday,
    'thursday': DateTime.thursday,
    'friday': DateTime.friday,
    'saturday': DateTime.saturday,
    'sunday': DateTime.sunday,
  };

  // Extract the starting time from a class time range.
  // Example: 14:00 - 15:20 becomes 14:00.
  static (int, int) startTime(String value) {
    final start = value.split(RegExp('[-–]')).first.trim();

    if (!RegExp(r'^([01]?\d|2[0-3]):[0-5]\d$').hasMatch(start)) {
      throw const FormatException(
        'Set a valid start time, for example 14:00.',
      );
    }

    final parts = start.split(':');

    return (
      int.parse(parts.first),
      int.parse(parts.last),
    );
  }

  // Week 10 in-class exercise: weekday correctness.

  // Test 1: Monday 09:00, asked Monday 08:00
  // Expected: Today at 09:00.

  // Test 2: Monday 09:00, asked Monday 10:00
  // Expected: Next Monday at 09:00.

  // Test 3: Tuesday & Thursday 14:00, asked Wednesday 11:00
  // Expected: Thursday at 14:00.

  static tz.TZDateTime nextOccurrence(
    String day,
    String time,
    tz.TZDateTime now,
  ) {
    final (hour, minute) = startTime(time);

    tz.TZDateTime? earliest;

    final days = day.toLowerCase().split(
      RegExp(r'&|,|\band\b'),
    );

    for (final name in days) {
      final weekday = weekdays[name.trim()];

      if (weekday == null) {
        throw const FormatException(
          'Use a valid weekday such as Tuesday or Tuesday & Thursday.',
        );
      }

      final daysAhead = (weekday - now.weekday) % 7;

      var date = tz.TZDateTime(
        now.location,
        now.year,
        now.month,
        now.day + daysAhead,
        hour,
        minute,
      );

      // If the class has passed, move to the following week.
      if (!date.isAfter(now)) {
        date = date.add(const Duration(days: 7));
      }

      // Choose the earliest available class day.
      if (earliest == null || date.isBefore(earliest)) {
        earliest = date;
      }
    }

    return earliest!;
  }

  static tz.TZDateTime classReminder(
    String day,
    String time,
    tz.TZDateTime now,
  ) {
    const lead = Duration(minutes: 15);

    // Find the next class that still allows a 15-minute reminder.
    return nextOccurrence(
      day,
      time,
      now.add(lead),
    ).subtract(lead);
  }

  // Assignment 8: daily Fajr reminder.
  static tz.TZDateTime nextFajr(
    String time,
    tz.TZDateTime now,
  ) {
    final (hour, minute) = startTime(time);

    final today = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    return today.isAfter(now)
        ? today
        : today.add(const Duration(days: 1));
  }
}