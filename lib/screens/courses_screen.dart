import 'package:flutter/material.dart';

import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favorites_screen.dart';
import 'package:campus_buddy_kict/models/course_detail_result.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  bool _favoritesOnly = false;

  late List<Course> _courses;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses);
  }

  // Toggle favourite status
  void _toggleFavorite(Course course) {
    final index = _courses.indexOf(course);

    if (index == -1) return;

    setState(() {
      _courses[index] = course.copyWith(isFavorite: !course.isFavorite);
    });
  }

  // Remove a course with confirmation
  Future<void> _removeCourse(Course course) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove course?'),
        content: Text('Are you sure you want to remove ${course.code}?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (!mounted || confirm != true) {
      return;
    }

    setState(() {
      _courses.remove(course);
    });
  }

  // Week 9: Confirm swipe removal for enrolled courses
  Future<bool> _confirmSwipeRemove(Course course) async {
    if (!course.enrolled) {
      return true;
    }

    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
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
          ),
        ) ??
        false;
  }

  // Week 9: Swipe to remove with Undo
  void _swipeRemoveCourse(Course course) {
    final originalIndex = _courses.indexWhere((c) => c.code == course.code);

    if (originalIndex == -1) return;

    final removed = _courses[originalIndex];

    setState(() {
      _courses.removeAt(originalIndex);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${removed.code} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            if (!mounted) return;

            // Prevent duplicate courses when restoring
            if (_courses.any((c) => c.code == removed.code)) {
              return;
            }

            setState(() {
              final restoreIndex = originalIndex
                  .clamp(0, _courses.length)
                  .toInt();

              _courses.insert(restoreIndex, removed);
            });
          },
        ),
      ),
    );
  }

  // Week 9: Long-press course menu
  void _showCourseMenu(Course course) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.star),
              title: const Text('Toggle favourite'),
              onTap: () {
                Navigator.pop(sheetContext);
                _toggleFavorite(course);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              onTap: () async {
                Navigator.pop(sheetContext);

                final confirmed = await _confirmSwipeRemove(course);

                if (!mounted || !confirmed) return;

                _swipeRemoveCourse(course);
              },
            ),
          ],
        ),
      ),
    );
  }

  // Week 6: Open the course detail page
  Future<void> _openCourseDetail(Course course) async {
    final result = await Navigator.push<CourseDetailResult>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );

    if (!mounted || result == null) return;

    final index = _courses.indexOf(course);
    if (index == -1) return;

    setState(() {
      if (result.removed) {
        _courses.removeAt(index);
      } else if (result.updatedCourse != null) {
        _courses[index] = result.updatedCourse!;
      }
    });
  }

  // Week 6: Clear Favourites
  Future<void> _clearAllFavorites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ClearFavoritesScreen()),
    );

    if (!mounted || confirmed != true) {
      return;
    }

    setState(() {
      for (int i = 0; i < _courses.length; i++) {
        _courses[i] = _courses[i].copyWith(isFavorite: false);
      }
    });
  }

  // Week 5: Add a new course
  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toSet()),
    );

    if (!mounted || course == null) {
      return;
    }

    setState(() {
      _courses.add(course);
    });
  }

  // Week 10: Calculate the next class occurrence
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

  // Week 10: Enable or cancel a class reminder
  Future<void> _toggleReminder(Course course) async {
    final id = course.code.hashCode;
    final enable = !course.reminderOn;

    try {
      if (enable) {
        final validTime = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$')
            .hasMatch(course.time);

        if (!validTime) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invalid or missing class time')),
          );
          return;
        }

        final when = _nextOccurrence(
          course.day,
          course.time,
        ).subtract(const Duration(minutes: 15));

        if (!when.isAfter(DateTime.now())) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Reminder time has already passed')),
          );
          return;
        }

        await ReminderService.schedule(
          id,
          course.code,
          '${course.name} starts in 15 minutes',
          when,
        );
      } else {
        await ReminderService.cancel(id);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to update reminder: $e')));
      return;
    }

    if (!mounted) return;
    final index = _courses.indexWhere((c) => c.code == course.code);
    if (index == -1) return;

    setState(() {
      _courses[index] = _courses[index].copyWith(reminderOn: enable);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          enable ? 'Reminder enabled for ${course.code}' : 'Reminder cancelled',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Total credit hours
    final totalCh = _courses.fold<int>(
      0,
      (sum, course) => sum + course.creditHours,
    );

    // Enrolled credit hours
    final enrolledCh = _courses
        .where((course) => course.enrolled)
        .fold<int>(0, (sum, course) => sum + course.creditHours);

    // List View: All days + favourites filter
    final shown = _courses.where((course) {
      return !_favoritesOnly || course.isFavorite;
    }).toList();

    // Grid View: all days + favourites filter
    final gridShown = _courses.where((course) {
      return !_favoritesOnly || course.isFavorite;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          // Clear favourite button
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Clear all favourites',
            onPressed: _clearAllFavorites,
          ),

          // Add course button
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add course',
            onPressed: _addCourse,
          ),

          // Switch between Grid and List
          IconButton(
            icon: Icon(_isGrid ? Icons.list : Icons.grid_on),
            tooltip: _isGrid ? 'Switch to List View' : 'Switch to Grid View',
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
          // Summary card
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${_courses.length} courses · '
                '$totalCh credit hours\n'
                'Enrolled: $enrolledCh CH',
              ),
            ),
          ),

          // Favourites-only filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('★ Favourites only'),
                selected: _favoritesOnly,
                onSelected: (selected) {
                  setState(() {
                    _favoritesOnly = selected;
                  });
                },
              ),
            ),
          ),

          // Grid View or List View
          Expanded(
            child: _isGrid
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 0.75,
                        ),
                    itemCount: gridShown.length,
                    itemBuilder: (context, index) {
                      final course = gridShown[index];

                      return Card(
                        child: InkWell(
                          onTap: () => _openCourseDetail(course),
                          onLongPress: () => _removeCourse(course),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(course.icon, size: 32),

                                const SizedBox(height: 8),

                                Text(
                                  course.code,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 4),

                                Text(
                                  course.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),

                                const SizedBox(height: 8),

                                Text(
                                  '${course.day} ${course.time}',
                                  style: const TextStyle(fontSize: 12),
                                ),

                                Text(
                                  course.venue,
                                  style: const TextStyle(fontSize: 12),
                                ),

                                Text(
                                  'Instructor: '
                                  '${course.instructor ?? 'TBA'}',
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  )
                // List View empty message
                // Week 9: Empty course list
                : shown.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),

                        const SizedBox(height: 16),

                        Text(
                          _courses.isEmpty
                              ? 'No courses — add one below'
                              : 'No favourite courses yet.',
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 16),

                        FilledButton.icon(
                          onPressed: _addCourse,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Course'),
                        ),
                      ],
                    ),
                  )
                // Week 9: Reorderable List View
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shown.length,

                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final reordered = List<Course>.of(shown);

                        final moved = reordered.removeAt(oldIndex);
                        reordered.insert(newIndex, moved);

                        int visibleIndex = 0;

                        for (int i = 0; i < _courses.length; i++) {
                          if (shown.contains(_courses[i])) {
                            _courses[i] = reordered[visibleIndex];
                            visibleIndex++;
                          }
                        }
                      });
                    },

                    itemBuilder: (context, index) {
                      final course = shown[index];

                      // Week 9: Swipe-remove is supported
                      // in list view only.
                      return Dismissible(
                        key: ValueKey(course.code),
                        direction: DismissDirection.endToStart,

                        // Red background when swiping
                        background: Container(
                          color: Colors.red.shade400,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),

                        // Confirm enrolled course removal
                        confirmDismiss: (_) {
                          return _confirmSwipeRemove(course);
                        },

                        // Remove course and show Undo
                        onDismissed: (_) {
                          _swipeRemoveCourse(course);
                        },

                        // Existing course ListTile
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

                          title: Text('${course.code} - ${course.name}'),

                          subtitle: Text(
                            '${course.day} ${course.time} '
                            '· ${course.venue}\n'
                            'Instructor: '
                            '${course.instructor ?? 'TBA'}',
                          ),

                          isThreeLine: true,

                          // Week 10: Reminder bell and favourite star
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                  color: course.reminderOn ? Colors.teal : null,
                                ),
                                tooltip: course.reminderOn
                                    ? 'Disable reminder'
                                    : 'Enable reminder',
                                onPressed: () => _toggleReminder(course),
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
                                onPressed: () => _toggleFavorite(course),
                              ),
                            ],
                          ),

                          // Week 6: Open detail page
                          onTap: () {
                            _openCourseDetail(course);
                          },

                          // Week 5: Long press to remove
                          onLongPress: () {
                            _showCourseMenu(course);
                          },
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
