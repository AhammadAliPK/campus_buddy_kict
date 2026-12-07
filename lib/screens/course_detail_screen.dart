import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/screens/edit_course_screen.dart';

/// What the detail page hands back to the list when it closes.
class CourseDetailResult {
  const CourseDetailResult({this.removed = false, this.course});

  final bool removed;
  final Course? course;
}

class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({super.key, required this.course});

  final Course course;

  Future<void> _edit(BuildContext context) async {
    final edited = await Navigator.push<Course>(
      context,
      MaterialPageRoute(builder: (_) => EditCourseScreen(course: course)),
    );
    if (edited != null && context.mounted) {
      Navigator.pop(context, CourseDetailResult(course: edited));
    }
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(course.code),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit course',
            onPressed: () => _edit(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    course.icon,
                    size: 48,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      course.name,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (course.enrolled)
                    const Chip(
                      avatar: Icon(Icons.check_circle, size: 18),
                      label: Text('Enrolled'),
                    ),
                  if (course.isFavorite)
                    const Chip(
                      avatar: Icon(Icons.star, size: 18, color: Colors.amber),
                      label: Text('Favourite'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _infoRow(Icons.schedule, 'Time', '${course.day} · ${course.time}'),
              _infoRow(Icons.place_outlined, 'Venue', course.venue),
              _infoRow(
                Icons.person_outline,
                'Instructor',
                course.instructor ?? 'TBA',
              ),
              _infoRow(
                Icons.hourglass_bottom,
                'Credit hours',
                '${course.creditHours} CH',
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove this course'),
                  onPressed: () => Navigator.pop(
                    context,
                    const CourseDetailResult(removed: true),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
