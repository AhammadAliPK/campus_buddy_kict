import 'dart:convert';
import 'dart:io';

import 'package:campus_buddy_kict/models/gregorian_day.dart';

void main() {
  const completeJson = '''
  {
    "date": "11-11-2026",
    "weekday": {
      "en": "Wednesday"
    },
    "month": {
      "number": 11,
      "en": "November"
    },
    "year": "2026"
  }
  ''';

  const missingWeekdayJson = '''
  {
    "date": "11-11-2026",
    "month": {
      "number": 11,
      "en": "November"
    },
    "year": "2026"
  }
  ''';

  final completeDay = GregorianDay.fromJson(
    jsonDecode(completeJson) as Map<String, dynamic>,
  );

  final missingWeekdayDay = GregorianDay.fromJson(
    jsonDecode(missingWeekdayJson) as Map<String, dynamic>,
  );

  stdout.writeln('Complete data:');
  stdout.writeln('Date: ${completeDay.date}');
  stdout.writeln('Weekday: ${completeDay.weekday}');
  stdout.writeln('Month: ${completeDay.month}');
  stdout.writeln('Year: ${completeDay.year}');

  stdout.writeln();
  stdout.writeln('Missing weekday:');
  stdout.writeln('Date: ${missingWeekdayDay.date}');
  stdout.writeln('Weekday: ${missingWeekdayDay.weekday}');
  stdout.writeln('Month: ${missingWeekdayDay.month}');
  stdout.writeln('Year: ${missingWeekdayDay.year}');
}
