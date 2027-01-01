import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favorites_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

import 'dart:io';

import 'dart:math';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  List<Course> _courses = [];
  bool _loading = true;

  bool _favoritesOnly = false;
  String _selectedDay = 'All';

  final _days = [
    'All',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    final courses = await NotesDb.instance.loadCourses();

    setState(() {
      _courses = courses;
      _loading = false;
    });

    await ReminderService.init();

    for (final course in courses) {
      if (course.reminderOn && course.time.isNotEmpty) {
        var when = _nextOccurrence(
          course.day,
          course.time,
        ).subtract(const Duration(minutes: 15));

        if (!when.isAfter(DateTime.now())) {
          when = when.add(const Duration(days: 7));
        }

        await ReminderService.schedule(
          course.code.hashCode,
          course.code,
          '${course.name} starts in 15 minutes',
          when,
        );
      }
    }
  }

  Future<void> _saveCourses() async {
    await NotesDb.instance.saveCourses(List.of(_courses));
  }

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });

    _saveCourses();
  }

  Future<void> _clearFavorites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ClearFavoritesScreen()),
    );

    if (!mounted) return;

    if (confirmed == true) {
      setState(() {
        for (int i = 0; i < _courses.length; i++) {
          _courses[i] = _courses[i].copyWith(isFavorite: false);
        }
      });
      await _saveCourses();
    }
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );

    if (course == null) return;

    setState(() => _courses.add(course));
    await _saveCourses();
  }

  Future<void> _openCourseDetail(Course course) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: course),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      setState(() {
        _courses.remove(course);
      });

      await _saveCourses();
    } else if (result is Course) {
      setState(() {
        final index = _courses.indexOf(course);

        if (index != -1) {
          _courses[index] = result;
        }
      });

      await _saveCourses();
    }
  }

  // Monday 09:00, asked Monday 08:00 -> Monday 09:00 (today).
  // Monday 09:00, asked Monday 10:00 -> next Monday 09:00.
  // Wednesday 14:00, asked Monday 10:00 -> Wednesday 14:00.

  DateTime _nextOccurrence(String day, String time) {
    const weekdays = {
      'Monday': DateTime.monday,
      'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday,
      'Thursday': DateTime.thursday,
      'Friday': DateTime.friday,
      'Saturday': DateTime.saturday,
      'Sunday': DateTime.sunday,
    };

    final now = DateTime.now();
    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    final targetDay = weekdays[day]!;
    final daysUntil = (targetDay - now.weekday + 7) % 7;

    var next = DateTime(now.year, now.month, now.day + daysUntil, hour, minute);

    if (!next.isAfter(now)) {
      next = next.add(const Duration(days: 7));
    }

    return next;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    int totalCh = 0;

    for (final c in _courses) {
      totalCh += c.creditHours;
    }

    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    final shown = _courses.where((course) {
      final matchesDay = _selectedDay == 'All' || course.day == _selectedDay;

      final matchesFavorite = !_favoritesOnly || course.isFavorite;

      return matchesDay && matchesFavorite;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Clear all favourites',
            onPressed: _clearFavorites,
          ),
          IconButton(icon: const Icon(Icons.add), onPressed: _addCourse),
          IconButton(
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list),
            tooltip: 'Grid view',
            onPressed: () {
              setState(() => _isGrid = !_isGrid);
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
                '${_courses.length} courses \u00B7 $totalCh credit hours\n'
                'Enrolled: $enrolledCh CH',
              ),
            ),
          ),

          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DropdownButton<String>(
                value: _selectedDay,
                items: _days.map((day) {
                  return DropdownMenuItem(value: day, child: Text(day));
                }).toList(),
                onChanged: (value) {
                  setState(() => _selectedDay = value!);
                },
              ),
              FilterChip(
                label: const Text('\u2605 favourites only'),
                selected: _favoritesOnly,
                onSelected: (selected) {
                  setState(() => _favoritesOnly = selected);
                },
              ),
            ],
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _courses.isEmpty
                              ? 'No courses \u2014 add one below'
                              : 'No matching courses',
                        ),
                        const SizedBox(height: 12),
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
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemCount: shown.length,
                    itemBuilder: (context, index) {
                      final course = shown[index];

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
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false, 
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shown.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final positions = shown
                            .map((course) => _courses.indexOf(course))
                            .toList();

                        final reordered = List<Course>.of(shown);
                        final moved = reordered.removeAt(oldIndex);
                        reordered.insert(newIndex, moved);

                        for (int i = 0; i < positions.length; i++) {
                          _courses[positions[i]] = reordered[i];
                        }
                      });

                      _saveCourses();
                    },
                    itemBuilder: (context, index) {
                      final course = shown[index];

                      // Swipe-remove works in list view only.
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
                          if (!course.enrolled) {
                            return true;
                          }

                          return await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Remove enrolled course?'),
                                  content: Text(
                                    '${course.code} is enrolled \u2014 remove anyway?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: const Text('Keep'),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: const Text('Remove'),
                                    ),
                                  ],
                                ),
                              ) ??
                              false;
                        },
                        onDismissed: (_) {
                          final originalIndex = _courses.indexOf(course);
                          final removed = _courses.removeAt(originalIndex);

                          setState(() {});
                          _saveCourses();

                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                duration: const Duration(seconds: 4),
                                content: Text('${removed.code} removed'),
                                action: SnackBarAction(
                                  label: 'UNDO',
                                  onPressed: () {
                                    setState(() {
                                      _courses.insert(
                                        min(originalIndex, _courses.length),
                                        removed,
                                      );
                                    });

                                    _saveCourses();
                                  },
                                ),
                              ),
                            );
                        },
                        child: ListTile(
                          onTap: () => _openCourseDetail(course),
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
                            '${course.name} \u00B7 ${course.day}'
                            '${course.time.isEmpty ? '' : ' \u00B7 ${course.time}'}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                ),
                                onPressed: () async {
                                  if (course.reminderOn) {
                                    await ReminderService.cancel(
                                      course.code.hashCode,
                                    );
                                  } else {
                                    final allowed =
                                        await ReminderService.hasPermission();

                                    if (!context.mounted) return;

                                    if (!allowed) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                Platform.isIOS
                                                    ? 'Settings > Notifications > Campus Buddy KICT'
                                                    : 'Settings > Apps > Campus Buddy KICT > Notifications',
                                              ),
                                            ),
                                          );
                                      return;
                                    }
                                    if (course.time.isEmpty) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'No class time available',
                                              ),
                                            ),
                                          );
                                      return;
                                    }

                                    final when = _nextOccurrence(
                                      course.day,
                                      course.time,
                                    ).subtract(const Duration(minutes: 15));

                                    if (!when.isAfter(DateTime.now())) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Reminder time has already passed',
                                          ),
                                        ),
                                      );
                                      return;
                                    }

                                    await ReminderService.schedule(
                                      course.code.hashCode,
                                      course.code,
                                      '${course.name} starts in 15 minutes',
                                      when,
                                    );
                                  }

                                  if (!mounted) return;

                                  final courseIndex = _courses.indexWhere(
                                    (c) => c.code == course.code,
                                  );

                                  if (courseIndex == -1) return;

                                  setState(() {
                                    _courses[courseIndex] =
                                        _courses[courseIndex].copyWith(
                                          reminderOn: !course.reminderOn,
                                        );
                                  });
                                  await _saveCourses();
                                },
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
                                onPressed: () =>
                                    _toggleFavorite(_courses.indexOf(course)),
                                ),
                                ReorderableDragStartListener(
                                  index: index,
                                  child: const Icon(Icons.drag_handle),
                                ),
                                ],
                                ),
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
                                            _toggleFavorite(_courses.indexOf(course));
                                            Navigator.pop(context);
                                          },
                                        ),
                                        ListTile(
                                          leading: const Icon(Icons.delete),
                                          title: const Text('Remove'),
                                          onTap: () {
                                            setState(() {
                                              _courses.remove(course);
                                            });

                                            _saveCourses();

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
