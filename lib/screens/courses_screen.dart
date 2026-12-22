import 'package:flutter/material.dart';

import 'package:campus_buddy_kict/data/courses.dart' as course_data;
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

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
    _courses = List.of(course_data.sampleCourses);
  }

  DateTime _nextOccurrence(String day, String time) {
    final parts = time.split(':');
    final now = DateTime.now();

    var when = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 1));
    }

    return when;
  }

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  Future<void> _addCourse() async {
    final newCourse = await showDialog<Course>(
      context: context,
      builder: (_) => const AddCourseDialog(),
    );

    if (newCourse == null) {
      return;
    }

    setState(() {
      _courses.add(newCourse);
    });
  }

  Future<void> _openCourseDetail(int index) async {
    final course = _courses[index];

    final removed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );

    if (removed == true && mounted) {
      setState(() {
        _courses.removeWhere((item) => item.code == course.code);
      });
    }
  }

  Future<bool> _confirmRemove(Course course) async {
    final isEnrolled = course.enrolled || course.code == 'CSCI 4311';

    if (!isEnrolled) {
      return true;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Remove enrolled course?'),
          content: Text('${course.code} is enrolled — remove anyway?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Keep'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  void _removeCourse(int index) {
    if (index < 0 || index >= _courses.length) {
      return;
    }

    final removedCourse = _courses.removeAt(index);

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${removedCourse.code} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            setState(() {
              if (index <= _courses.length) {
                _courses.insert(index, removedCourse);
              } else {
                _courses.add(removedCourse);
              }
            });
          },
        ),
      ),
    );
  }

  void _showCourseMenu(int index) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.star),
                title: const Text('Toggle favourite'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _toggleFavorite(index);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete),
                title: const Text('Remove'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _removeCourse(index);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _reorderCourses(int oldIndex, int newIndex) {
    setState(() {
      final moved = _courses.removeAt(oldIndex);

      if (newIndex > oldIndex) {
        newIndex--;
      }

      _courses.insert(newIndex, moved);
    });
  }

  Future<void> _toggleReminder(int index) async {
    final course = _courses[index];
    final id = course.code.hashCode;

    if (course.reminderOn) {
      await ReminderService.cancel(id);
    } else {
      if (course.time.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Add a class time before enabling reminder.'),
          ),
        );
        return;
      }

      final classTime = _nextOccurrence(course.day, course.time);

      final reminderTime = classTime.subtract(const Duration(minutes: 15));

      await ReminderService.schedule(
        id,
        course.code,
        '${course.name} starts in 15 minutes',
        reminderTime,
      );
    }

    setState(() {
      _courses[index] = _courses[index].copyWith(
        reminderOn: !course.reminderOn,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    int totalCh = 0;

    for (final course in _courses) {
      totalCh += course.creditHours;
    }

    final enrolledCh = _courses
        .where((course) => course.enrolled)
        .fold<int>(0, (sum, course) => sum + course.creditHours);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add course',
            onPressed: _addCourse,
          ),
          IconButton(
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list),
            tooltip: 'Grid view',
            onPressed: () {
              setState(() {
                _isGrid = !_isGrid;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${_courses.length} courses · $totalCh credit hours\n'
                'Enrolled: $enrolledCh CH',
              ),
            ),
          ),
          Expanded(
            child: _isGrid
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemCount: _courses.length,
                    itemBuilder: (context, index) {
                      final course = _courses[index];

                      return GestureDetector(
                        onTap: () => _openCourseDetail(index),
                        child: Card(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  course.enrolled
                                      ? Icons.check_circle
                                      : course.icon,
                                  size: 40,
                                  color: course.enrolled ? Colors.green : null,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  course.code,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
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
                        ),
                      );
                    },
                  )
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _courses.length,
                    onReorder: _reorderCourses,
                    itemBuilder: (context, index) {
                      final course = _courses[index];

                      return Dismissible(
                        key: ValueKey(course.code),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red.shade400,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (_) {
                          return _confirmRemove(course);
                        },
                        onDismissed: (_) {
                          _removeCourse(index);
                        },
                        child: ListTile(
                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Icon(
                              course.enrolled
                                  ? Icons.check_circle
                                  : course.icon,
                              color: course.enrolled
                                  ? Colors.green
                                  : Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
                            ),
                          ),
                          title: Text(course.code),
                          subtitle: Text(
                            '${course.name} · ${course.day}'
                            '${course.time.isNotEmpty ? ' · ${course.time}' : ''}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                  color: course.reminderOn
                                      ? Colors.teal
                                      : Colors.grey,
                                ),
                                tooltip: 'Class reminder',
                                onPressed: () => _toggleReminder(index),
                              ),
                              IconButton(
                                icon: Icon(
                                  course.isFavorite
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: course.isFavorite
                                      ? Colors.amber
                                      : null,
                                ),
                                onPressed: () => _toggleFavorite(index),
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                child: const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Icon(Icons.drag_handle),
                                ),
                              ),
                            ],
                          ),
                          onTap: () => _openCourseDetail(index),
                          onLongPress: () => _showCourseMenu(index),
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
