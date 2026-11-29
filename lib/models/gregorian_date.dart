class GregorianDate {
  final String date;
  final String weekday;
  final String month;
  final String year;

  const GregorianDate({
    required this.date,
    required this.weekday,
    required this.month,
    required this.year,
  });

  factory GregorianDate.fromJson(Map<String, dynamic> json) {
    final weekdayJson = json['weekday'] as Map<String, dynamic>?;
    final monthJson = json['month'] as Map<String, dynamic>?;

    return GregorianDate(
      date: json['date'] as String? ?? '',
      weekday: weekdayJson?['en'] as String? ?? 'Unknown',
      month: monthJson?['en'] as String? ?? 'Unknown',
      year: json['year'] as String? ?? '',
    );
  }
}

void main() {
  final sample = GregorianDate.fromJson({
    'date': '20-01-2588',
    'month': {'en': 'January'},
    'year': '2588',
  });

  print(sample.date);
  print(sample.weekday);
  print(sample.month);
  print(sample.year);
}