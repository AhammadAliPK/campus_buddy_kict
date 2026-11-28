class GregorianDay {
  final String date;
  final String weekday;
  final String month;
  final String year;

  const GregorianDay({
    required this.date,
    required this.weekday,
    required this.month,
    required this.year,
  });

  factory GregorianDay.fromJson(Map<String, dynamic> json) {
    final weekdayJson = json['weekday'] as Map<String, dynamic>?;
    final monthJson = json['month'] as Map<String, dynamic>?;

    return GregorianDay(
      date: json['date'] as String? ?? 'Unknown',
      weekday: weekdayJson?['en'] as String? ?? 'Unknown',
      month: monthJson?['en'] as String? ?? 'Unknown',
      year: json['year'] as String? ?? 'Unknown',
    );
  }
}
