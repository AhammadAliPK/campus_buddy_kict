import 'package:campus_buddy_kict/screens/course_detail.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/clear_favourite.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  bool _showFavouritesOnly = false;
  bool _isLoading = true;

  List<Course> _courses = [];

  String _selectedDay = 'All';

  final List<String> _days = ['All', 'M-W', 'T-TH', 'FRI'];

  final NotesDb _db = NotesDb.instance;

  // Filter and sort courses
  List<Course> get _filteredCourses {
    final dayValues = {'M-W': 1, 'T-TH': 2, 'FRI': 5};

    final result = _courses.where((course) {
      final matchesDay = _selectedDay == 'All' || course.day == _selectedDay;

      final matchesFavourite = !_showFavouritesOnly || course.isFavourite;

      return matchesDay && matchesFavourite;
    }).toList();

    result.sort(
      (a, b) => (dayValues[a.day] ?? 8).compareTo(dayValues[b.day] ?? 8),
    );

    return result;
  }

  // Load courses from SQLite
  Future<void> _loadCourses() async {
    try {
      var savedCourses = await _db.listCourses();

      // Insert sample courses only on the first run
      if (savedCourses.isEmpty) {
        for (final course in sampleCourses) {
          await _db.insertCourse(course);
        }

        savedCourses = await _db.listCourses();
      }

      // Display saved courses in Debug Console
      await _db.debugCourses();

      if (!mounted) return;

      setState(() {
        _courses = savedCourses;
        _isLoading = false;
      });

      // Restore reminders after loading saved courses
      await _restoreReminders();
    } catch (e) {
      debugPrint('Error loading courses: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load courses from database.')),
      );
    }
  }

  // Generate a stable notification ID from the course code
  int _reminderId(String code) {
    int result = 0;

    for (final character in code.codeUnits) {
      result = (result * 31 + character) & 0x7fffffff;
    }

    return result == 0 ? 1 : result;
  }

  // Restore reminders for courses that have reminders enabled
  Future<void> _restoreReminders() async {
    for (final course in _courses) {
      if (!course.reminderOn || course.time.isEmpty) {
        continue;
      }

      try {
        var when = _nextOccurrence(
          course.day,
          course.time,
        ).subtract(const Duration(minutes: 15));

        if (!when.isAfter(DateTime.now())) {
          when = DateTime.now().add(const Duration(seconds: 10));
        }

        await ReminderService.schedule(
          _reminderId(course.code),
          course.code,
          '${course.name} starts in 15 minutes',
          when,
        );
      } catch (e) {
        debugPrint('Unable to restore reminder for ${course.code}: $e');
      }
    }
  }

  // Toggle favourite
  Future<void> _toggleFavorite(Course course) async {
    final index = _courses.indexWhere((c) => c.code == course.code);

    if (index == -1) return;

    final updatedCourse = _courses[index].copyWith(
      isFavourite: !_courses[index].isFavourite,
    );

    setState(() {
      _courses[index] = updatedCourse;
    });

    await _db.updateCourse(updatedCourse);
  }

  // Toggle enrolled
  Future<void> _toggleEnrolled(Course course) async {
    final index = _courses.indexWhere((c) => c.code == course.code);

    if (index == -1) return;

    final updatedCourse = _courses[index].copyWith(
      enrolled: !_courses[index].enrolled,
    );

    setState(() {
      _courses[index] = updatedCourse;
    });

    await _db.updateCourse(updatedCourse);
  }

  // Add course
  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (context) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );

    if (!mounted || course == null) return;

    try {
      await _db.insertCourse(course);

      if (!mounted) return;

      setState(() {
        _courses.add(course);
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${course.code} added')));
    } catch (e) {
      debugPrint('Error adding course: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save course. Check its course code.'),
        ),
      );
    }
  }

  // Remove a course and cancel its reminder
  Future<void> _removeCourse(Course course) async {
    await ReminderService.cancel(_reminderId(course.code));
    await _db.deleteCourse(course.code);

    if (!mounted) return;

    setState(() {
      _courses.removeWhere((c) => c.code == course.code);
    });
  }

  // Schedule or cancel a course reminder
  Future<void> _toggleReminder(Course course) async {
    final index = _courses.indexWhere((c) => c.code == course.code);

    if (index == -1) return;

    if (course.reminderOn) {
      await ReminderService.cancel(_reminderId(course.code));

      final updatedCourse = course.copyWith(reminderOn: false);

      setState(() {
        _courses[index] = updatedCourse;
      });

      await _db.updateCourse(updatedCourse);
    } else {
      if (course.time.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please add the class time before enabling reminders.',
            ),
          ),
        );
        return;
      }

      try {
        var when = _nextOccurrence(
          course.day,
          course.time,
        ).subtract(const Duration(minutes: 15));

        if (!when.isAfter(DateTime.now())) {
          when = DateTime.now().add(const Duration(seconds: 10));
        }

        await ReminderService.schedule(
          _reminderId(course.code),
          course.code,
          '${course.name} starts in 15 minutes',
          when,
        );

        final updatedCourse = course.copyWith(reminderOn: true);

        if (!mounted) return;

        setState(() {
          _courses[index] = updatedCourse;
        });

        await _db.updateCourse(updatedCourse);
      } catch (e) {
        debugPrint('Error scheduling reminder: $e');

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to schedule reminder.')),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  // Clear all favourites
  Future<void> _confirmClearFavourites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ClearFavouritesConfirmScreen()),
    );

    if (!mounted || confirmed != true) return;

    final updatedCourses = _courses.map((course) {
      return course.copyWith(isFavourite: false);
    }).toList();

    setState(() {
      _courses = updatedCourses;
    });

    for (final course in updatedCourses) {
      await _db.updateCourse(course);
    }
  }

  // Find the next occurrence of a class
  DateTime _nextOccurrence(String day, String time) {
    final dayValues = {
      'M-W': [DateTime.monday, DateTime.wednesday],
      'T-TH': [DateTime.tuesday, DateTime.thursday],
      'FRI': [DateTime.friday],
    };

    final targetDays = dayValues[day];

    if (targetDays == null) {
      throw ArgumentError('Invalid course day: $day');
    }

    final now = DateTime.now();

    final parts = time.split(':');

    if (parts.length != 2) {
      throw FormatException('Invalid course time: $time');
    }

    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw FormatException('Invalid course time: $time');
    }

    DateTime? nextOccurrence;

    for (final targetDay in targetDays) {
      final daysUntil = (targetDay - now.weekday + 7) % 7;

      final occurrence = DateTime(
        now.year,
        now.month,
        now.day + daysUntil,
        hour,
        minute,
      );

      if (occurrence.isAfter(now)) {
        if (nextOccurrence == null || occurrence.isBefore(nextOccurrence)) {
          nextOccurrence = occurrence;
        }
      }
    }

    if (nextOccurrence == null) {
      final targetDay = targetDays.first;

      final daysUntil = (targetDay - now.weekday + 7) % 7;

      nextOccurrence = DateTime(
        now.year,
        now.month,
        now.day + daysUntil + 7,
        hour,
        minute,
      );
    }

    return nextOccurrence;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Courses')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final courses = _filteredCourses;

    final totalCh = _courses.fold<int>(0, (sum, c) => sum + c.creditHours);

    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            onPressed: _confirmClearFavourites,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear All Favourites',
          ),
          IconButton(
            onPressed: _addCourse,
            icon: const Icon(Icons.add),
            tooltip: 'Add course',
          ),
          IconButton(
            icon: Icon(_isGrid ? Icons.grid_on : Icons.list),
            tooltip: 'Change view',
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
          // Course summary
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

          // Day filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              children: _days.map((day) {
                return ChoiceChip(
                  label: Text(day),
                  selected: _selectedDay == day,
                  onSelected: (selected) {
                    setState(() {
                      _selectedDay = day;
                    });
                  },
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 8),

          // Favourites filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                avatar: const Icon(Icons.star, color: Colors.amber, size: 18),
                label: const Text('Favourites only'),
                selected: _showFavouritesOnly,
                onSelected: (value) {
                  setState(() {
                    _showFavouritesOnly = value;
                  });
                },
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Course list or grid
          Expanded(
            child: courses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.menu_book,
                          size: 60,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No courses - add one below',
                          style: TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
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
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemCount: courses.length,
                    itemBuilder: (context, index) {
                      final course = courses[index];

                      return Card(
                        child: InkWell(
                          onTap: () => _toggleEnrolled(course),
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
                                Icon(
                                  course.isFavourite
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: course.isFavourite
                                      ? Colors.amber
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: courses.length,
                    itemBuilder: (context, index) {
                      final course = courses[index];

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
                                    '${course.code} is enrolled - remove anyway?',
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

                        onDismissed: (_) async {
                          final actualIndex = _courses.indexWhere(
                            (c) => c.code == course.code,
                          );

                          if (actualIndex == -1) return;

                          final removed = _courses[actualIndex];

                          await _removeCourse(removed);

                          if (!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${removed.code} removed'),
                              action: SnackBarAction(
                                label: 'UNDO',
                                onPressed: () async {
                                  try {
                                    await _db.insertCourse(removed);

                                    if (!mounted) return;

                                    setState(() {
                                      _courses.insert(
                                        actualIndex
                                            .clamp(0, _courses.length)
                                            .toInt(),
                                        removed,
                                      );
                                    });

                                    if (removed.reminderOn &&
                                        removed.time.isNotEmpty) {
                                      var when = _nextOccurrence(
                                        removed.day,
                                        removed.time,
                                      ).subtract(const Duration(minutes: 15));

                                      if (!when.isAfter(DateTime.now())) {
                                        when = DateTime.now().add(
                                          const Duration(seconds: 10),
                                        );
                                      }

                                      await ReminderService.schedule(
                                        _reminderId(removed.code),
                                        removed.code,
                                        '${removed.name} starts in 15 minutes',
                                        when,
                                      );
                                    }
                                  } catch (e) {
                                    debugPrint('Undo failed: $e');
                                  }
                                },
                              ),
                            ),
                          );
                        },

                        child: ListTile(
                          leading: IconButton(
                            onPressed: () => _toggleEnrolled(course),
                            icon: CircleAvatar(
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
                          ),

                          title: Text(course.code),

                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,

                          subtitle: Text('${course.name} · ${course.day}'),

                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                ),
                                onPressed: () => _toggleReminder(course),
                              ),

                              IconButton(
                                icon: Icon(
                                  course.isFavourite
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: course.isFavourite
                                      ? Colors.amber
                                      : null,
                                ),
                                onPressed: () => _toggleFavorite(course),
                              ),

                              PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert),
                                onSelected: (value) async {
                                  if (value == 'remove') {
                                    await _removeCourse(course);
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'remove',
                                    child: Text('Remove'),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CourseDetailScreen(
                                  course: course,
                                  existingCodes: _courses
                                      .map((c) => c.code)
                                      .toList(),
                                ),
                              ),
                            );

                            if (!mounted || result == null) {
                              return;
                            }

                            if (result is Course) {
                              final oldCourseIndex = _courses.indexWhere(
                                (c) => c.code == course.code,
                              );

                              if (oldCourseIndex == -1) return;

                              // If the course code changed,
                              // remove the old database row.
                              if (result.code != course.code) {
                                await ReminderService.cancel(
                                  _reminderId(course.code),
                                );

                                await _db.deleteCourse(course.code);

                                await _db.insertCourse(result);
                              } else {
                                await _db.updateCourse(result);
                              }

                              if (!mounted) return;

                              setState(() {
                                _courses[oldCourseIndex] = result;
                              });

                              // Refresh its reminder if enabled.
                              if (result.reminderOn && result.time.isNotEmpty) {
                                var when = _nextOccurrence(
                                  result.day,
                                  result.time,
                                ).subtract(const Duration(minutes: 15));

                                if (!when.isAfter(DateTime.now())) {
                                  when = DateTime.now().add(
                                    const Duration(seconds: 10),
                                  );
                                }

                                await ReminderService.schedule(
                                  _reminderId(result.code),
                                  result.code,
                                  '${result.name} starts in 15 minutes',
                                  when,
                                );
                              } else {
                                await ReminderService.cancel(
                                  _reminderId(result.code),
                                );
                              }
                            } else if (result == true) {
                              await _removeCourse(course);
                            }
                          },
                        ),
                      );
                    },

                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final moved = courses.removeAt(oldIndex);
                        courses.insert(newIndex, moved);

                        // Keep the underlying list in the
                        // same visible order.
                        final visibleCodes = courses.map((c) => c.code).toSet();

                        final reorderedVisible = courses.toList();

                        int visibleIndex = 0;

                        for (int i = 0; i < _courses.length; i++) {
                          if (visibleCodes.contains(_courses[i].code)) {
                            _courses[i] = reorderedVisible[visibleIndex++];
                          }
                        }
                      });
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
