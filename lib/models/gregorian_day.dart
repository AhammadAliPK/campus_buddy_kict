/// One day's `gregorian` part from GET /v1/hijriCalendarByCity.
///
/// Shape (the part we read):
///   "gregorian": {
///     "date": "08-12-2026",
///     "weekday": { "en": "Tuesday" },
///     "month":   { "number": 12, "en": "December" },
///     "year": "2026"
///   }
///
/// Defensive on purpose: a missing key, a missing nested object, or a value of
/// the wrong type becomes '—' instead of crashing the app.
class GregorianDay {
  final String date, weekday, month, year;

  const GregorianDay({
    required this.date,
    required this.weekday,
    required this.month,
    required this.year,
  });

  factory GregorianDay.fromJson(Map<String, dynamic> json) {
    // `is` checks (not `as`) so a wrong type falls through to the default.
    String text(Object? v) => v is String ? v : '—';

    // Nested objects may be absent entirely: weekday.en, month.en.
    String nested(String key, String inner) {
      final obj = json[key];
      return obj is Map<String, dynamic> ? text(obj[inner]) : '—';
    }

    // The API sends year as a string; tolerate a number too.
    final y = json['year'];

    return GregorianDay(
      date: text(json['date']),
      weekday: nested('weekday', 'en'),
      month: nested('month', 'en'),
      year: y is int ? '$y' : text(y),
    );
  }
}
