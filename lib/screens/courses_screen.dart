import 'package:flutter/material.dart';

import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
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
  bool _loading = true;
  String? _loadError;

  List<Course> _courses = [];

  Future<void> _pendingSave = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    try {
      final courses = await NotesDb.instance.loadCourses();

      if (!mounted) return;

      setState(() {
        _courses = courses;
        _loading = false;
        _loadError = null;
      });

      await _restoreReminders();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _loadError = 'Unable to load courses: $e';
      });
    }
  }

  Future<void> _saveCourses() {
    final snapshot = List<Course>.of(_courses);

    _pendingSave = _pendingSave.then((_) async {
      try {
        await NotesDb.instance.saveCourses(snapshot);
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unable to save courses: $e')));
      }
    });

    return _pendingSave;
  }

  // Stable notification ID across application restarts.
  int _reminderId(String code) {
    int hash = 0;

    for (final unit in code.codeUnits) {
      hash = (hash * 31 + unit) & 0x3fffffff;
    }

    return hash + 2000;
  }

  Future<void> _scheduleCourseReminder(Course course) async {
    final validTime = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$')
        .hasMatch(course.time);

    if (!validTime) {
      throw const FormatException('Invalid class time');
    }

    await ReminderService.init();

    final when = _nextOccurrence(
      course.day,
      course.time,
    ).subtract(const Duration(minutes: 15));

    await ReminderService.schedule(
      _reminderId(course.code),
      course.code,
      '${course.name} starts in 15 minutes',
      when,
    );
  }

  Future<void> _restoreReminders() async {
    final courses = List<Course>.of(_courses);

    for (final course in courses) {
      if (course.reminderOn) {
        try {
          await _scheduleCourseReminder(course);
        } catch (e) {
          debugPrint('Unable to restore ${course.code}: $e');
        }
      }
    }
  }

  Future<void> _cancelCourseReminder(Course course) async {
    try {
      await ReminderService.init();
      await ReminderService.cancel(_reminderId(course.code));
    } catch (e) {
      debugPrint('Unable to cancel ${course.code}: $e');
    }
  }

  // Toggle favourite status
  void _toggleFavorite(Course course) {
    final index = _courses.indexWhere((c) => c.code == course.code);

    if (index == -1) return;

    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });

    _saveCourses();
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
      _courses.removeWhere((c) => c.code == course.code);
    });

    await _saveCourses();
    await _cancelCourseReminder(course);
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

    _saveCourses();

    final cancellation = _cancelCourseReminder(removed);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${removed.code} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () async {
            if (!mounted) return;

            if (_courses.any((c) => c.code == removed.code)) {
              return;
            }

            setState(() {
              final restoreIndex = originalIndex
                  .clamp(0, _courses.length)
                  .toInt();

              _courses.insert(restoreIndex, removed);
            });

            await _saveCourses();
            await cancellation;

            if (removed.reminderOn &&
                _courses.any((c) => c.code == removed.code && c.reminderOn)) {
              try {
                await _scheduleCourseReminder(removed);
              } catch (e) {
                debugPrint('Unable to restore reminder: $e');
              }
            }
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

    final index = _courses.indexWhere((c) => c.code == course.code);

    if (index == -1) return;

    setState(() {
      if (result.removed) {
        _courses.removeAt(index);
      } else if (result.updatedCourse != null) {
        _courses[index] = result.updatedCourse!;
      }
    });

    await _saveCourses();

    if (result.removed) {
      await _cancelCourseReminder(course);
    } else if (result.updatedCourse != null) {
      final updated = result.updatedCourse!;

      await _cancelCourseReminder(course);

      if (updated.reminderOn) {
        try {
          await _scheduleCourseReminder(updated);
        } catch (e) {
          debugPrint('Unable to update reminder: $e');
        }
      }
    }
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

    await _saveCourses();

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

    await _saveCourses();

    setState(() {
      _courses.add(course);
    });
  }

  // Week 10: Calculate the next class occurrence
  DateTime _nextOccurrence(String day, String time) {
    const weekdays = {
      'monday': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'friday': DateTime.friday,
      'saturday': DateTime.saturday,
      'sunday': DateTime.sunday,
    };

    final targetDay = weekdays[day.trim().toLowerCase()];

    if (targetDay == null) {
      throw FormatException('Invalid class day: $day');
    }

    final parts = time.split(':');
    final now = DateTime.now();

    final daysUntil = (targetDay - now.weekday + 7) % 7;

    var when = DateTime(
      now.year,
      now.month,
      now.day + daysUntil,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    if (!when.subtract(const Duration(minutes: 15)).isAfter(now)) {
      when = when.add(const Duration(days: 7));
    }

    return when;
  }

  // Week 10: Enable or cancel a class reminder
  Future<void> _toggleReminder(Course course) async {
    final enable = !course.reminderOn;

    try {
      if (enable) {
        await _scheduleCourseReminder(course);
      } else {
        await ReminderService.init();
        await ReminderService.cancel(_reminderId(course.code));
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

    await _saveCourses();

    if (!mounted) return;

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
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Courses')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Courses')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loadError!),
              TextButton(onPressed: _loadCourses, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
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
                      _saveCourses();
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
