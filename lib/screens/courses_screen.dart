import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart' hide Course;
import 'package:campus_buddy_kict/models/course.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late List<Course> _courses;
  final Set<String> _favoriteCodes = <String>{};

  @override
  void initState() {
    super.initState();
    _courses = List<Course>.from(sampleCourses);
  }

  void _toggleFavorite(String code) {
    setState(() {
      if (_favoriteCodes.contains(code)) {
        _favoriteCodes.remove(code);
      } else {
        _favoriteCodes.add(code);
      }
    });
  }

  void _openMenu(BuildContext context, int index) {
    final course = _courses[index];
    final isFav = _favoriteCodes.contains(course.code);

    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(isFav ? Icons.star : Icons.star_border),
              title: const Text('Toggle favourite'),
              onTap: () {
                _toggleFavorite(course.code);
                Navigator.pop(sheetContext);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              onTap: () {
                final removed = _courses.removeAt(index);
                _favoriteCodes.remove(removed.code);
                setState(() {});
                Navigator.pop(sheetContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${removed.code} removed'),
                    action: SnackBarAction(
                      label: 'UNDO',
                      onPressed: () =>
                          setState(() => _courses.insert(index, removed)),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int enrolledCredits = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    return Scaffold(
      appBar: AppBar(
        title: Text('Courses ($enrolledCredits cr)'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _courses.length,
        itemBuilder: (context, index) {
          final course = _courses[index];
          final isFav = _favoriteCodes.contains(course.code);

          return Dismissible(
            key: ValueKey(course.code),
            // Dismissible is used on the list view only, not the grid view.
            direction: DismissDirection.endToStart,
            background: Container(
              color: Colors.red.shade400,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 24),
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            confirmDismiss: (_) async {
              if (!course.enrolled) return true;
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Remove enrolled course?'),
                  content: Text('${course.code} is enrolled — remove anyway?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Keep'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Remove'),
                    ),
                  ],
                ),
              );
              return confirmed ?? false;
            },
            onDismissed: (_) {
              final removed = _courses.removeAt(index);
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${removed.code} removed'),
                  action: SnackBarAction(
                    label: 'UNDO',
                    onPressed: () =>
                        setState(() => _courses.insert(index, removed)),
                  ),
                ),
              );
            },
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor:
                    course.enrolled ? Colors.green.shade100 : null,
                child: Icon(
                  course.enrolled ? Icons.check : course.icon,
                  color: course.enrolled ? Colors.green.shade800 : null,
                ),
              ),
              title: Text(course.name), // change to match lib/models/course.dart
              subtitle: Text('${course.code} · ${course.day}'),
              trailing: IconButton(
                icon: Icon(isFav ? Icons.star : Icons.star_border),
                onPressed: () => _toggleFavorite(course.code),
              ),
              onLongPress: () => _openMenu(context, index),
            ),
          );
        },
      ),
    );
  }
}
