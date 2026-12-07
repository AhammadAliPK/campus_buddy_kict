import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false; 

  late List<Course> _courses;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses); 
  }

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(isFavorite: !_courses[index].isFavorite);
    });
  }
  
  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (context) => const AddCourseDialog(),
    );
    if (course == null) return;
    setState(() => _courses.add(course));
  }

  void _toggleEnrolled(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(enrolled: !_courses[index].enrolled);
    });
  }

  @override
  Widget build(BuildContext context) {
    int totalCh = 0;
    for (final c in _courses) {
      totalCh = totalCh + c.creditHours;
    }
    final enrolledCh = _courses
      .where((c) => c.enrolled)
      .fold<int>(0, (sum, c) => sum + c.creditHours);

    // final shown = sampleCourses.where((c) => c.day == 'Monday').toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _addCourse,
          ),
          IconButton(
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list),
            tooltip: 'Grid view',
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('${_courses.length} courses, $totalCh credit hours\nEnrolled: $enrolledCh CH'),
            ),
          ),
          Expanded(
            child: _courses.isEmpty
                ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('No courses — add one below'),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _addCourse,
                        icon: const Icon(Icons.add),
                        label: const Text('Add course'),
                      ),
                    ],
                  ),
                )
                : _isGrid
                    ? GridView.builder(
                        padding: const EdgeInsets.all(8),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, 
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        // itemCount: shown.length,
                        itemCount: _courses.length,
                        itemBuilder: (context, index) {
                          final course = _courses[index];
                          return Card(
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(course.icon, size: 40),
                                  const SizedBox(height: 8),
                                  Text(
                                    course.code,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    course.name,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _courses.length,
                        itemBuilder: (context, index) {
                          final course = _courses[index];
                          // Swipe-remove is kept in the list view only; Dismissible does not fit the grid view.
                          return Dismissible(
                            key: ValueKey(course.code),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Colors.red.shade400,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            confirmDismiss: (_) async {
                              if (!course.enrolled) return true;
                              return await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Remove enrolled course?'),
                                      content: Text('${course.code} is enrolled — remove anyway?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context, false),
                                          child: const Text('Keep'),
                                        ),
                                        FilledButton(
                                          onPressed: () => Navigator.pop(context, true),
                                          child: const Text('Remove'),
                                        ),
                                      ],
                                    ),
                                  ) ??
                                  false;
                            },
                            onDismissed: (_) {
                              final removed = _courses.removeAt(index);
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('${removed.code} removed'),
                                  action: SnackBarAction(
                                    label: 'UNDO',
                                    onPressed: () => setState(() => _courses.insert(index, removed)),
                                  ),
                                ),
                              );
                            },
                            child: ListTile(
                              tileColor: index.isOdd
                                  ? Colors.black.withValues(alpha: 0.03)
                                  : null,
                              leading: CircleAvatar(
                                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                child: Icon(
                                  course.enrolled ? Icons.check_circle : course.icon,
                                  color: course.enrolled
                                      ? Colors.green
                                      : Theme.of(context).colorScheme.onPrimaryContainer,
                                ),
                              ),
                              title: Text(course.code),
                              subtitle: Text(
                                '${course.day} ${course.time} • ${course.venue ?? 'TBA'}\n${course.instructor ?? 'TBA'}',
                              ),
                              trailing: IconButton(
                                icon: Icon(
                                  course.isFavorite ? Icons.star : Icons.star_border,
                                  color: course.isFavorite ? Colors.amber : null,
                                ),
                                onPressed: () => _toggleFavorite(index),
                              ),
                              onTap: () async {
                                final result = await Navigator.push<Object?>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CourseDetailScreen(course: _courses[index]),
                                  ),
                                );

                                if (result == true) {
                                  setState(() => _courses.removeAt(index));
                                } else if (result is Course) {
                                  setState(() => _courses[index] = result);
                                }
                              },
                              onLongPress: () => showModalBottomSheet(
                                context: context,
                                builder: (context) => SafeArea(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ListTile(
                                        leading: const Icon(Icons.star),
                                        title: const Text('Toggle favourite'),
                                        onTap: () {
                                          _toggleFavorite(index);
                                          Navigator.pop(context);
                                        },
                                      ),
                                      ListTile(
                                        leading: const Icon(Icons.delete),
                                        title: const Text('Remove'),
                                        onTap: () {
                                          _courses.removeAt(index);
                                          setState(() {});
                                          Navigator.pop(context);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}