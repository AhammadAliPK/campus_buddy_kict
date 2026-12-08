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
