class GregorianCalendarDay {
  final String date;
  final String? weekday;
  final String? month;
  final String year;

  const GregorianCalendarDay({
    required this.date,
    required this.weekday,
    required this.month,
    required this.year,
  });

  factory GregorianCalendarDay.fromJson(Map<String, dynamic> json) {
    return GregorianCalendarDay(
      date: json['date'] as String,
      weekday: _englishName(json['weekday']),
      month: _englishName(json['month']),
      year: json['year'] as String,
    );
  }
}

String? _englishName(Object? value) {
  if (value is! Map) {
    return null;
  }

  final name = value['en'];
  return name is String ? name : null;
}
