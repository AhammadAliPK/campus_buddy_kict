import 'dart:async';

import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  late List<Course> _courses;
  late final Future<void> _reminderStatus;
  final _busyReminders = <String>{};
  static const _leadTime = Duration(minutes: 15);

  Future<void> _loadReminderStatus() async {
    try {
      final pending = await ReminderService.pendingIds();
      if (!mounted) return;
      setState(() {
        for (var i = 0; i < _courses.length; i++) {
          final course = _courses[i];
          _courses[i] = course.copyWith(
            reminderOn: pending.contains(ReminderService.courseId(course.code)),
          );
        }
      });
    } catch (error) {
      debugPrint('Could not read scheduled class reminders: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleReminder(String code) async {
    if (_busyReminders.contains(code)) return;
    setState(() => _busyReminders.add(code));
    try {
      await _reminderStatus;
      if (!mounted) return;
      final course = _courses.firstWhere((row) => row.code == code);
      final id = ReminderService.courseId(code);
      if (course.reminderOn) {
        await ReminderService.cancel(id);
      } else {
        final start = ReminderService.nextClass(
          course.day,
          course.time,
          DateTime.now().add(_leadTime),
        );
        if (start == null) {
          _showMessage('This course needs a valid day and start time.');
          return;
        }
        final scheduled = await ReminderService.schedule(
          id: id,
          title: code,
          body: '${course.name} starts in 15 minutes',
          when: start.subtract(_leadTime),
        );
        if (!scheduled) {
          if (mounted) _showMessage('The reminder time has passed. Try again.');
          return;
        }
      }
      if (!mounted) return;
      final index = _courses.indexWhere((row) => row.code == code);
      if (index >= 0) {
        setState(() {
          _courses[index] = _courses[index].copyWith(
            reminderOn: !course.reminderOn,
          );
        });
      }
    } on ReminderPermissionDenied catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (error) {
      if (mounted) _showMessage('Could not update the reminder for $code.');
    } finally {
      if (mounted) setState(() => _busyReminders.remove(code));
    }
  }

  Future<void> _cancelRemovedReminder(String code) async {
    try {
      await ReminderService.cancel(ReminderService.courseId(code));
    } catch (error) {
      if (mounted) _showMessage('Could not cancel the reminder for $code.');
    }
  }

  static const _dayOrder = {
    'Monday': 1,
    'Tuesday': 2,
    'Wednesday': 3,
    'Thursday': 4,
    'Friday': 5,
  };

  void _sortByDay() {
    _courses.sort((a, b) {
      final dayA = _dayOrder[a.day] ?? 99;
      final dayB = _dayOrder[b.day] ?? 99;
      if (dayA != dayB) return dayA.compareTo(dayB);
      return a.time.compareTo(b.time);
    });
  }

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  Future<bool> _confirmRemoval(Course course) async {
    if (_busyReminders.contains(course.code)) return false;
    if (!course.enrolled) return true;

    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Remove enrolled course?'),
            content: Text('${course.code} is enrolled. Remove it?'),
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
  }

  void _removeCourse(String code) {
    final index = _courses.indexWhere((course) => course.code == code);
    if (index < 0) return;
    final removed = _courses[index];

    setState(() => _courses.removeAt(index));
    if (removed.reminderOn) unawaited(_cancelRemovedReminder(code));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$code removed'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            if (!mounted || _courses.any((course) => course.code == code)) {
              return;
            }
            final restoreIndex = index.clamp(0, _courses.length);
            setState(
              () => _courses.insert(
                restoreIndex,
                removed.copyWith(reminderOn: false),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showCourseActions(Course course) {
    showModalBottomSheet<void>(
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
                final index = _courses.indexWhere(
                  (row) => row.code == course.code,
                );
                if (index >= 0) _toggleFavorite(index);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              onTap: () async {
                Navigator.pop(sheetContext);
                if (await _confirmRemoval(course) && mounted) {
                  _removeCourse(course.code);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDuplicateCourse(String code) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$code is already in your courses')));
  }

  Future<void> _clearFavourites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => const ConfirmScreen(message: 'Clear all Favourites?'),
      ),
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      for (var index = 0; index < _courses.length; index++) {
        _courses[index] = _courses[index].copyWith(isFavorite: false);
      }
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => const AddCourseDialog(),
    );
    if (!mounted || course == null) return;
    if (_courses.any((row) => row.code == course.code)) {
      _showDuplicateCourse(course.code);
      return;
    }
    setState(() {
      _courses.add(course);
      _sortByDay();
    });
  }

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses);
    _sortByDay();
    _reminderStatus = _loadReminderStatus();
  }

  @override
  Widget build(BuildContext context) {
    int totalCh = 0; // ← NEW
    for (final c in _courses) {
      totalCh = totalCh + c.creditHours;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear_all),
            tooltip: 'Clear all Favourites',
            onPressed: _clearFavourites,
          ),
          IconButton(icon: const Icon(Icons.add), onPressed: _addCourse),
          IconButton(
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list),
            tooltip: 'Grid view',
            onPressed: () =>
                setState(() => _isGrid = !_isGrid), // D. wires this up
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('${_courses.length} courses · $totalCh credit hours'),
            ),
          ),
          Expanded(
            child: _courses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No courses. Add one below.'),
                        FilledButton(
                          onPressed: _addCourse,
                          child: const Text('Add course'),
                        ),
                      ],
                    ),
                  )
                : _isGrid
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, // two cards per row
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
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
                      );
                    },
                  )
                // Swipe removal is available in the list view.
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _courses.length,
                    buildDefaultDragHandles: false,
                    onReorderItem: (oldIndex, newIndex) => setState(() {
                      final moved = _courses.removeAt(oldIndex);
                      _courses.insert(newIndex, moved);
                    }),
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
                        confirmDismiss: (_) => _confirmRemoval(course),
                        onDismissed: (_) => _removeCourse(course.code),
                        child: ListTile(
                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Icon(
                              course.enrolled ? Icons.check : course.icon,
                              color: course.enrolled
                                  ? Colors.green.shade800
                                  : Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
                            ),
                          ),
                          title: Text(course.code),
                          subtitle: Text(
                            '${course.day.substring(0, 3)} ${course.time}\n ${course.instructor ?? 'TBA'}',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: course.reminderOn
                                    ? 'Cancel reminder'
                                    : 'Set class reminder',
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                ),
                                onPressed: _busyReminders.contains(course.code)
                                    ? null
                                    : () => _toggleReminder(course.code),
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
                                child: const Tooltip(
                                  message: 'Drag to reorder',
                                  child: Padding(
                                    padding: EdgeInsets.all(8),
                                    child: Icon(Icons.drag_handle),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          onLongPress: () => _showCourseActions(course),
                          onTap: () async {
                            if (_busyReminders.contains(course.code)) return;
                            final result = await Navigator.push<Object>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    CourseDetailScreen(course: course),
                              ),
                            );
                            if (!mounted || result == null) return;
                            final currentIndex = _courses.indexWhere(
                              (row) => row.code == course.code,
                            );
                            if (currentIndex < 0) return;
                            if (result == true) {
                              _removeCourse(course.code);
                            } else if (result is Course) {
                              if (result.code != course.code &&
                                  _courses.any(
                                    (row) => row.code == result.code,
                                  )) {
                                _showDuplicateCourse(result.code);
                                return;
                              }
                              final current = _courses[currentIndex];
                              final keepReminder =
                                  current.reminderOn &&
                                  current.code == result.code &&
                                  current.name == result.name &&
                                  current.day == result.day &&
                                  current.time == result.time;
                              if (current.reminderOn && !keepReminder) {
                                unawaited(_cancelRemovedReminder(current.code));
                              }
                              setState(() {
                                _courses[currentIndex] = result.copyWith(
                                  reminderOn: keepReminder,
                                );
                                _sortByDay();
                              });
                            }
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
