import 'package:flutter_test/flutter_test.dart';
import 'package:campus_buddy_kict/services/class_schedule.dart';

void main() {
  // 2027-01-04 is a Monday.
  final mon8 = DateTime(2027, 1, 4, 8, 0);

  group('nextOccurrence (in-class exercise examples)', () {
    test('Monday 09:00, asked Monday 08:00 -> today 09:00', () {
      expect(nextOccurrence('Monday', '09:00', now: mon8),
          DateTime(2027, 1, 4, 9, 0));
    });

    test('Monday 09:00, asked Monday 10:00 -> next Monday 09:00', () {
      expect(nextOccurrence('Monday', '09:00', now: DateTime(2027, 1, 4, 10)),
          DateTime(2027, 1, 11, 9, 0));
    });

    test('Tue & Thu 3:30 PM, asked Wednesday noon -> Thursday 15:30', () {
      expect(
          nextOccurrence('Tue & Thu', '3:30–4:50 PM',
              now: DateTime(2027, 1, 6, 12)),
          DateTime(2027, 1, 7, 15, 30));
    });

    test('Fri across a month end', () {
      expect(nextOccurrence('Fri', '11:30 AM–12:50 PM',
              now: DateTime(2027, 1, 30, 9)), // Saturday
          DateTime(2027, 2, 5, 11, 30));
    });

    test('TBA -> null', () {
      expect(nextOccurrence('Tue & Thu', 'TBA', now: mon8), isNull);
    });
  });

  group('parseStartTime', () {
    test('start borrows PM from the end', () {
      expect(parseStartTime('3:30–4:50 PM'), (15, 30));
      expect(parseStartTime('8:00–10:00 PM'), (20, 0));
    });
    test('own AM wins', () {
      expect(parseStartTime('11:30 AM–12:50 PM'), (11, 30));
      expect(parseStartTime('10:00–11:20 AM'), (10, 0));
    });
    test('borrowed PM that would pass the end means AM', () {
      expect(parseStartTime('11:00–12:20 PM'), (11, 0));
    });
    test('24-hour', () {
      expect(parseStartTime('14:00'), (14, 0));
    });
  });
}
