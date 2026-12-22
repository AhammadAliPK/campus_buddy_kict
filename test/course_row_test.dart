import 'package:flutter_test/flutter_test.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';

void main() {
  test('Course survives toRow/fromRow for every sample', () {
    for (final c in sampleCourses) {
      final back = Course.fromRow(c.toRow());
      expect(back.toRow(), c.toRow());
      expect(back.icon, c.icon);
      expect(back.days, c.days);
    }
  });
}
