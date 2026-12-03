import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

// a pushed route: data comes in through the constructor,
// and the Remove button answers back with Navigator.pop(context, true)
class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({super.key, required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(course.code)), // back arrow appears by itself
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Icon(course.icon, size: 64),
          const SizedBox(height: 12),
          Text(
            course.name,
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.calendar_today),
            title: Text('${course.day}, ${course.time}'),
          ),
          ListTile(leading: const Icon(Icons.place), title: Text(course.venue)),
          ListTile(
            leading: const Icon(Icons.person),
            title: Text(course.instructor ?? 'TBA'),
          ),
          ListTile(
            leading: const Icon(Icons.timer),
            title: Text('${course.creditHours} credit hours'),
          ),
          ListTile(
            leading: Icon(
              course.enrolled ? Icons.check_circle : Icons.circle_outlined,
              color: course.enrolled ? Colors.green : null,
            ),
            title: Text(course.enrolled ? 'Enrolled' : 'Not enrolled'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true), // the "answer"
            icon: const Icon(Icons.delete),
            label: const Text('Remove course'),
          ),
        ],
      ),
    );
  }
}
