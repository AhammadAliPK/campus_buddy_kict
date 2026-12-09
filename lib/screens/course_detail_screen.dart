import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/screens/edit_course_screen.dart';

class CourseDetailScreen extends StatelessWidget {
  final Course course;

  const CourseDetailScreen({super.key, required this.course});

  Future<void> _editCourse(BuildContext context) async {
    final updatedCourse = await Navigator.push<Course>(
      context,
      MaterialPageRoute(builder: (_) => EditCourseScreen(course: course)),
    );

    if (updatedCourse == null || !context.mounted) return;

    Navigator.pop(context, updatedCourse);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(course.code),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit course',
            onPressed: () => _editCourse(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  course.icon,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    course.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Course code: ${course.code}'),
            const SizedBox(height: 12),
            Text('Credit hours: ${course.creditHours}'),
            const SizedBox(height: 12),
            Text('Day: ${course.day}'),
            const SizedBox(height: 12),
            Text('Favourite: ${course.isFavorite ? "Yes" : "No"}'),
            const SizedBox(height: 12),
            Text(
              'Enrollment: ${course.enrolled ? "Enrolled" : "Not enrolled"}',
            ),
            const Spacer(),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: Icon(
                  course.enrolled
                      ? Icons.remove_circle_outline
                      : Icons.check_circle_outline,
                ),
                label: Text(
                  course.enrolled ? 'Unenroll from course' : 'Enroll in course',
                ),
                onPressed: () {
                  Navigator.pop(
                    context,
                    course.copyWith(enrolled: !course.enrolled),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove this course'),
                onPressed: () => Navigator.pop(context, true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
