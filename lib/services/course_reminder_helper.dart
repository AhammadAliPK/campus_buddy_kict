import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CourseReminderHelper {
  static int notificationId(Course course) =>
      '${course.code}_${course.day}'.hashCode & 0x7fffffff;

  static DateTime? nextOccurrence(String day, String time) {
    const dayNumbers = {
      'Monday': DateTime.monday,
      'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday,
      'Thursday': DateTime.thursday,
      'Friday': DateTime.friday,
      'Saturday': DateTime.saturday,
      'Sunday': DateTime.sunday,
    };

    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(time);
    if (match == null) return null;

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final upper = time.toUpperCase();
    final startPart = time.split('-').first.toUpperCase();

    if (startPart.contains('PM') && hour < 12) {
      hour += 12;
    } else if (startPart.contains('AM') && hour == 12) {
      hour = 0;
    } else if (!startPart.contains('AM') && !startPart.contains('PM')) {
      if (upper.contains('PM') && hour < 12) {
        final endMatch = time.contains('-')
            ? RegExp(r'(\d{1,2}):(\d{2})').firstMatch(time.split('-')[1])
            : null;
        final endHour =
            endMatch != null ? int.parse(endMatch.group(1)!) : hour;
        final crossesNoon = endHour == 12 && hour < 12;
        if (!crossesNoon) hour += 12;
      } else if (upper.contains('AM') && hour == 12) {
        hour = 0;
      }
    }

    final now = DateTime.now();
    final targetWeekday = dayNumbers[day] ?? now.weekday;
    final daysAhead = (targetWeekday - now.weekday + 7) % 7;

    var when = DateTime(now.year, now.month, now.day + daysAhead, hour, minute);
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 7));
    }
    return when;
  }

  static Future<bool> scheduleFor(Course course) async {
    final next = nextOccurrence(course.day, course.time);
    if (next == null) return false;
    final when = next.subtract(const Duration(minutes: 15));
    await ReminderService.schedule(
      notificationId(course),
      course.code,
      '${course.name} starts in 15 minutes',
      when,
    );
    return true;
  }

  static Future<void> restoreAll() async {
    final courses = await NotesDb.instance.loadOrSeedCourses();
    for (final course in courses) {
      if (course.reminderOn) {
        await scheduleFor(course);
      }
    }
  }
}