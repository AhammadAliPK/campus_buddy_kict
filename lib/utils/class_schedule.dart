DateTime nextOccurrence(String day, String time) {
  final startTime = time.split(RegExp(r'[-–]')).first.trim();
  final parts = startTime.split(':');

  final now = DateTime.now();

  final dayNumbers = {
    'Monday': DateTime.monday,
    'Tuesday': DateTime.tuesday,
    'Wednesday': DateTime.wednesday,
    'Thursday': DateTime.thursday,
    'Friday': DateTime.friday,
    'Saturday': DateTime.saturday,
    'Sunday': DateTime.sunday,
  };

  final classDays = day.split('&').map((d) => d.trim());

  DateTime? nextClass;

  for (final classDay in classDays) {
    final weekday = dayNumbers[classDay];

    if (weekday == null) continue;

    var daysUntil = (weekday - now.weekday + 7) % 7;

    var occurrence = DateTime(
      now.year,
      now.month,
      now.day + daysUntil,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    if (!occurrence.isAfter(now)) {
      occurrence = occurrence.add(const Duration(days: 7));
    }

    if (nextClass == null || occurrence.isBefore(nextClass)) {
      nextClass = occurrence;
    }
  }

  return nextClass ?? now;
}