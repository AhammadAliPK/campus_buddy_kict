import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/services/class_schedule.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

/// "Class in 15 minutes" reminders for courses. Used by the bell on the
/// Courses screen and by [restoreAll] when the app starts.
class CourseReminders {
  static int idFor(Course c) => c.code.hashCode; // stable id per course

  /// Schedules a reminder 15 minutes before the course's next class.
  /// Returns false if the course has no usable day/time (e.g. 'TBA').
  static Future<bool> schedule(Course c) async {
    // The next class that is still more than 15 minutes away, so the
    // reminder itself lands in the future.
    final start = nextOccurrence(
      c.day,
      c.time,
      now: DateTime.now().add(const Duration(minutes: 15)),
    );
    if (start == null) return false;
    await ReminderService.schedule(
      idFor(c),
      c.code,
      '${c.name} starts in 15 minutes',
      start.subtract(const Duration(minutes: 15)),
    );
    return true;
  }

  static Future<void> cancel(Course c) => ReminderService.cancel(idFor(c));

  /// Homework 2: each reminder is for one class only, so once it fires the
  /// bell would stay on with nothing scheduled. On every app start, schedule
  /// the next class again for every course whose bell is on. Scheduling with
  /// the same id replaces the old reminder, so nothing is doubled.
  static Future<void> restoreAll() async {
    try {
      await ReminderService.init(); // time zone must be set before scheduling
      final courses = await NotesDb.instance.listCourses();
      for (final c in courses.where((c) => c.reminderOn)) {
        await schedule(c);
      }
    } catch (_) {
      // No database or notifications (e.g. in widget tests): nothing to do.
    }
  }
}
