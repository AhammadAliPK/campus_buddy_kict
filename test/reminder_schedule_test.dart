import 'package:flutter_test/flutter_test.dart';

import 'package:campus_buddy_kict/services/reminder_schedule.dart';

void main() {
  group('parseCourseStartTime', () {
    test('parses single times and common dash variants', () {
      final enDash = parseCourseStartTime('09:00–10:30')!;
      expect(enDash.hour, 9);
      expect(enDash.minute, 0);

      final hyphen = parseCourseStartTime('9:05 - 10:30')!;
      expect(hyphen.hour, 9);
      expect(hyphen.minute, 5);

      final single = parseCourseStartTime('14:45')!;
      expect(single.hour, 14);
      expect(single.minute, 45);
    });

    test('rejects missing, malformed and impossible times', () {
      for (final value in [
        '',
        '   ',
        '—',
        'abc',
        '09:00–10:30–12:00',
        '24:00',
        '09:60',
        '09:00–25:00',
        '10:30–09:00',
        '09:00–09:00',
        '9:5',
      ]) {
        expect(parseCourseStartTime(value), isNull, reason: value);
      }
    });
  });

  group('parseCourseWeekday', () {
    test('maps day names case-insensitively', () {
      expect(parseCourseWeekday('Monday'), DateTime.monday);
      expect(parseCourseWeekday(' sunday '), DateTime.sunday);
      expect(parseCourseWeekday('WEDNESDAY'), DateTime.wednesday);
      expect(parseCourseWeekday('Funday'), isNull);
      expect(parseCourseWeekday(''), isNull);
    });
  });

  group('reminderOccurrenceFor', () {
    test('schedules today 15 minutes before class', () {
      final now = DateTime.utc(2026, 12, 14, 7); // Monday
      final occurrence = reminderOccurrenceFor(
        day: 'Monday',
        time: '09:00–10:30',
        now: now,
      )!;

      expect(occurrence.classStartAt, DateTime.utc(2026, 12, 14, 9));
      expect(occurrence.reminderAt, DateTime.utc(2026, 12, 14, 8, 45));
      expect(occurrence.rolledToNextWeek, isFalse);
      expect(occurrence.startsSoon, isFalse);
    });

    test('rolls to next week when today class already started', () {
      final now = DateTime.utc(2026, 12, 14, 10); // Monday after class
      final occurrence = reminderOccurrenceFor(
        day: 'Monday',
        time: '09:00–10:30',
        now: now,
      )!;

      expect(occurrence.classStartAt, DateTime.utc(2026, 12, 21, 9));
      expect(occurrence.reminderAt, DateTime.utc(2026, 12, 21, 8, 45));
      expect(occurrence.rolledToNextWeek, isTrue);
      expect(occurrence.startsSoon, isFalse);
    });

    test('class starting in 10 minutes rolls but reports startsSoon', () {
      final now = DateTime.utc(2026, 12, 14, 8, 50); // Monday
      final occurrence = reminderOccurrenceFor(
        day: 'Monday',
        time: '09:00',
        now: now,
      )!;

      expect(occurrence.startsSoon, isTrue);
      expect(occurrence.rolledToNextWeek, isTrue);
      expect(occurrence.classStartAt, DateTime.utc(2026, 12, 21, 9));
      expect(occurrence.reminderAt, DateTime.utc(2026, 12, 21, 8, 45));
    });

    test('exact 15-minute boundary counts as startsSoon and rolls', () {
      final now = DateTime.utc(2026, 12, 14, 8, 45); // reminder time == now
      final occurrence = reminderOccurrenceFor(
        day: 'Monday',
        time: '09:00',
        now: now,
      )!;

      expect(occurrence.startsSoon, isTrue);
      expect(occurrence.rolledToNextWeek, isTrue);
      expect(occurrence.reminderAt, DateTime.utc(2026, 12, 21, 8, 45));
    });

    test('future weekday points at the upcoming class', () {
      final now = DateTime.utc(2026, 12, 15, 7); // Tuesday
      final occurrence = reminderOccurrenceFor(
        day: 'Monday',
        time: '09:00',
        now: now,
      )!;

      expect(occurrence.classStartAt, DateTime.utc(2026, 12, 21, 9));
      expect(occurrence.reminderAt, DateTime.utc(2026, 12, 21, 8, 45));
      expect(occurrence.rolledToNextWeek, isFalse);
      expect(occurrence.startsSoon, isFalse);
    });

    test('cross-midnight class keeps the lead time on the previous day', () {
      final occurrence = reminderOccurrenceFor(
        day: 'Tuesday',
        time: '00:10',
        now: DateTime.utc(2026, 12, 14, 23),
      )!;

      expect(occurrence.classStartAt, DateTime.utc(2026, 12, 15, 0, 10));
      expect(occurrence.reminderAt, DateTime.utc(2026, 12, 14, 23, 55));
      expect(occurrence.rolledToNextWeek, isFalse);
    });

    test('returns null when day or time cannot be scheduled', () {
      final now = DateTime.utc(2026, 12, 14, 7);
      expect(reminderOccurrenceFor(day: 'Monday', time: '—', now: now), isNull);
      expect(
        reminderOccurrenceFor(day: 'Funday', time: '09:00', now: now),
        isNull,
      );
    });
  });

  group('reminderNotificationId', () {
    test('is stable across whitespace and casing', () {
      final base = reminderNotificationId('CSCI 4311');
      expect(reminderNotificationId(' csci   4311 '), base);
      expect(reminderNotificationId('CSCI 1301'), isNot(base));
      expect(base, greaterThan(0));
      expect(base, lessThanOrEqualTo(0x7fffffff));
    });
  });
}
