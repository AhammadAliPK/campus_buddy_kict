/// Pure scheduling helpers for weekly class reminders.
///
/// Nothing in this file touches Flutter plugins, platform channels or the
/// timezone database, so every rule here can be unit-tested directly.
library;

const Duration defaultReminderLeadTime = Duration(minutes: 15);

class ReminderStartTime {
  final int hour;
  final int minute;

  const ReminderStartTime(this.hour, this.minute);
}

/// When the next reminder should fire.
///
/// [reminderAt] and [classStartAt] are UTC [DateTime] values used as
/// timezone-free "wall clock" markers. The notification service copies their
/// year/month/day/hour/minute fields into `Asia/Kuala_Lumpur` time. This keeps
/// scheduling independent of the host machine's timezone and daylight-saving
/// rules.
class ReminderOccurrence {
  final DateTime reminderAt;
  final DateTime classStartAt;
  final bool rolledToNextWeek;
  final bool startsSoon;

  const ReminderOccurrence({
    required this.reminderAt,
    required this.classStartAt,
    required this.rolledToNextWeek,
    required this.startsSoon,
  });
}

String normalizeReminderCode(String code) {
  return code.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
}

/// Parses the start of a course time such as `09:00–10:30`, `09:00 - 10:30`
/// or `09:00`. Invalid ranges (bad hours/minutes or an end before the start)
/// return `null`.
ReminderStartTime? parseCourseStartTime(String value) {
  final text = value.trim();
  if (text.isEmpty) {
    return null;
  }
  final parts = text.split(RegExp(r'\s*[–—-]\s*'));
  if (parts.length > 2) {
    return null;
  }
  final start = _parseClock(parts.first);
  if (start == null) {
    return null;
  }
  if (parts.length == 2) {
    final end = _parseClock(parts[1]);
    if (end == null) {
      return null;
    }
    final startMinutes = start.hour * 60 + start.minute;
    final endMinutes = end.hour * 60 + end.minute;
    if (endMinutes <= startMinutes) {
      return null;
    }
  }
  return start;
}

ReminderStartTime? _parseClock(String value) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value.trim());
  if (match == null) {
    return null;
  }
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  if (hour > 23 || minute > 59) {
    return null;
  }
  return ReminderStartTime(hour, minute);
}

const Map<String, int> _weekdayNumbers = {
  'monday': DateTime.monday,
  'tuesday': DateTime.tuesday,
  'wednesday': DateTime.wednesday,
  'thursday': DateTime.thursday,
  'friday': DateTime.friday,
  'saturday': DateTime.saturday,
  'sunday': DateTime.sunday,
};

int? parseCourseWeekday(String day) {
  return _weekdayNumbers[day.trim().toLowerCase()];
}

/// Computes the next weekly occurrence for [day] and [time], 15 minutes before
/// the class starts by default.
///
/// If today's reminder time is already in the past (the class has started or
/// starts within the lead time), the reminder rolls to next week's class.
/// [ReminderOccurrence.startsSoon] is true when the class is still in the
/// future but starts within the lead time.
ReminderOccurrence? reminderOccurrenceFor({
  required String day,
  required String time,
  required DateTime now,
  Duration leadTime = defaultReminderLeadTime,
}) {
  final start = parseCourseStartTime(time);
  final weekday = parseCourseWeekday(day);
  if (start == null || weekday == null) {
    return null;
  }

  final naiveNow = DateTime.utc(
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute,
    now.second,
    now.millisecond,
    now.microsecond,
  );
  final daysAhead = (weekday - naiveNow.weekday) % 7;
  var classStart = DateTime.utc(
    naiveNow.year,
    naiveNow.month,
    naiveNow.day + daysAhead,
    start.hour,
    start.minute,
  );
  var reminderAt = classStart.subtract(leadTime);
  var rolled = false;
  var startsSoon = false;

  if (!reminderAt.isAfter(naiveNow)) {
    final untilClass = classStart.difference(naiveNow);
    if (untilClass > Duration.zero && untilClass <= leadTime) {
      startsSoon = true;
    }
    classStart = classStart.add(const Duration(days: 7));
    reminderAt = classStart.subtract(leadTime);
    rolled = true;
  }

  return ReminderOccurrence(
    reminderAt: reminderAt,
    classStartAt: classStart,
    rolledToNextWeek: rolled,
    startsSoon: startsSoon,
  );
}

/// Stable positive 31-bit notification id derived from a course code.
///
/// FNV-1a is used instead of `String.hashCode` because Dart does not guarantee
/// that `hashCode` stays stable between runs/platforms.
int reminderNotificationId(String code) {
  var hash = 0x811c9dc5;
  for (final unit in normalizeReminderCode(code).codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash == 0 ? 1 : hash;
}
