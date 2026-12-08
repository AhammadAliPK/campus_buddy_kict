import 'package:flutter_test/flutter_test.dart';
import 'package:campus_buddy_kict/models/gregorian_calendar_day.dart';

void main() {
  group('GregorianCalendarDay.fromJson', () {
    test('reads the requested Gregorian fields', () {
      final day = GregorianCalendarDay.fromJson({
        'date': '08/12/2026',
        'weekday': {'en': 'Tuesday'},
        'month': {'en': 'December'},
        'year': '2026',
      });

      expect(day.date, '08/12/2026');
      expect(day.weekday, 'Tuesday');
      expect(day.month, 'December');
      expect(day.year, '2026');
    });

    test('allows weekday to be absent', () {
      final day = GregorianCalendarDay.fromJson({
        'date': '08/12/2026',
        'month': {'en': 'December'},
        'year': '2026',
      });

      expect(day.weekday, isNull);
    });
  });
}
