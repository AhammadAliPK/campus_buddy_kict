// Week 8 exercise: model a second endpoint.
// GET /v1/hijriCalendarByCity returns a whole month. This reads ONE day's
// "gregorian" part, for example:
//   "gregorian": {"date": "06-12-2026", "weekday": {"en": "Sunday"},
//                 "month": {"number": 12, "en": "December"}, "year": "2026"}

class GregorianDay {
  final String date, weekday, month, year;

  const GregorianDay({
    required this.date,
    required this.weekday,
    required this.month,
    required this.year,
  });

  factory GregorianDay.fromJson(Map<String, dynamic> json) {
    final weekday = json['weekday'] as Map<String, dynamic>?;
    final month = json['month'] as Map<String, dynamic>?;
    return GregorianDay(
      date: json['date'] as String? ?? '—',
      weekday: weekday?['en'] as String? ?? '—',
      month: month?['en'] as String? ?? '—',
      year: json['year'] as String? ?? '—',
    );
  }
}

// Can it survive a missing weekday? Yes. weekday is read with "as Map?" and
// "?.", so if it's missing it becomes null instead of crashing, and "?? '—'"
// shows a dash. If I had written json['weekday']['en'] directly, a missing
// weekday would crash the app.
