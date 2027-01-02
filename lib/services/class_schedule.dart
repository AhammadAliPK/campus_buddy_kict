/// Week 10: turn a course's day + time text into the next real class start.
///
/// Days look like 'Tue & Thu', 'Fri', 'Monday' or 'Mon, Wed'.
/// Times look like '3:30–4:50 PM', '11:30 AM–12:50 PM' or '14:00'.
library;

const _weekdays = {
  'mon': DateTime.monday,
  'tue': DateTime.tuesday,
  'wed': DateTime.wednesday,
  'thu': DateTime.thursday,
  'fri': DateTime.friday,
  'sat': DateTime.saturday,
  'sun': DateTime.sunday,
};

/// 'Tue & Thu' -> {DateTime.tuesday, DateTime.thursday}.
Set<int> parseDays(String day) => {
      for (final word in day.toLowerCase().split(RegExp('[^a-z]+')))
        if (word.length >= 3 && _weekdays.containsKey(word.substring(0, 3)))
          _weekdays[word.substring(0, 3)]!,
    };

/// Start time of a class as (hour, minute) in 24-hour form, or null for
/// 'TBA' / anything without a time in it.
(int, int)? parseStartTime(String time) {
  final matches = RegExp(r'(\d{1,2}):(\d{2})\s*([AaPp][Mm])?')
      .allMatches(time)
      .toList();
  if (matches.isEmpty) return null;

  int to24(int h, String? ampm) {
    if (ampm == null) return h;
    final pm = ampm.toLowerCase() == 'pm';
    return (h % 12) + (pm ? 12 : 0);
  }

  final start = matches.first;
  var hour = int.parse(start.group(1)!);
  final minute = int.parse(start.group(2)!);
  if (hour > 23 || minute > 59) return null;

  final ownAmPm = start.group(3);
  final endAmPm = matches.last.group(3);
  if (ownAmPm != null) {
    hour = to24(hour, ownAmPm);
  } else if (endAmPm != null && matches.length > 1) {
    // '3:30–4:50 PM': the start borrows the end's PM...
    hour = to24(hour, endAmPm);
    final end = matches.last;
    final endMinutes = to24(int.parse(end.group(1)!), endAmPm) * 60 +
        int.parse(end.group(2)!);
    // ...unless that would put it after the end ('11:00–12:20 PM' = 11 AM).
    if (hour * 60 + minute > endMinutes) hour -= 12;
  }
  return (hour, minute);
}

/// In-class exercise: the next time this class STARTS, strictly after [now]
/// (today if it is still ahead, otherwise later in the week). Null when the
/// day or time can't be read (e.g. 'TBA').
///
/// Test examples (also checked in test/class_schedule_test.dart):
///   'Monday' 09:00, asked Monday 08:00    -> today (Monday) 09:00
///   'Monday' 09:00, asked Monday 10:00    -> next Monday 09:00
///   'Tue & Thu' 3:30 PM, asked Wed 12:00  -> Thursday 15:30 (the nearer day)
DateTime? nextOccurrence(String day, String time, {DateTime? now}) {
  final days = parseDays(day);
  final start = parseStartTime(time);
  if (days.isEmpty || start == null) return null;
  final (hour, minute) = start;
  final from = now ?? DateTime.now();

  // Look at today and the next 7 days; the first matching weekday wins.
  for (var offset = 0; offset <= 7; offset++) {
    final when =
        DateTime(from.year, from.month, from.day + offset, hour, minute);
    if (days.contains(when.weekday) && when.isAfter(from)) return when;
  }
  return null; // unreachable: a week always contains each weekday
}
