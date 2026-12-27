import 'package:flutter_test/flutter_test.dart';
import 'package:campus_buddy_kict/utils/class_schedule.dart';

void main() {
  test('Monday class should return today if time has not passed', () {
    final result = nextOccurrence('Monday', '09:00–10:00');

    expect(result.weekday, DateTime.monday);
    expect(result.hour, 9);
    expect(result.minute, 0);
  });

  test('Multiple class days should return the nearest occurrence', () {
    final result = nextOccurrence('Tuesday & Thursday', '14:00–15:00');

    expect(
      [DateTime.tuesday, DateTime.thursday],
      contains(result.weekday),
    );
  });

  test('Invalid weekday should return current time', () {
    final result = nextOccurrence('InvalidDay', '09:00–10:00');

    expect(result.difference(DateTime.now()).inSeconds.abs(), lessThan(2));
  });
}