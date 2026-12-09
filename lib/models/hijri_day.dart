class HijriDay {
  final String date;
  final String weekday;
  final String month;
  final String year;

  const HijriDay({
    required this.date,
    required this.weekday,
    required this.month,
    required this.year,
  });

  factory HijriDay.fromJson(Map<String, dynamic> gregorianJson) {
    String getEnglishName(dynamic value) {
      if (value is Map) {
        return value['en']?.toString() ?? '—';
      }

      return '—';
    }

    return HijriDay(
      date: gregorianJson['date']?.toString() ?? '—',
      weekday: getEnglishName(gregorianJson['weekday']),
      month: getEnglishName(gregorianJson['month']),
      year: gregorianJson['year']?.toString() ?? '—',
    );
  }
}
