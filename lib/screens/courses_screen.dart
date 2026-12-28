import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favourites_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  bool _favoritesOnly = false;

  String _selectedDay = 'All days';

  final List<String> _days = [
    'All days',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  late List<Course> _courses;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses);
  }

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  void _toggleEnrolled(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );

    if (course == null) return;

    setState(() {
      _courses.add(course);
    });
  }

  Future<void> _openCourseDetail(Course course) async {
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );

    if (!mounted) return;

    if (result == true) {
      // Remove the course
      setState(() {
        _courses.remove(course);
      });
    } else if (result is Course) {
      // Update the edited course
      setState(() {
        final index = _courses.indexOf(course);

        if (index != -1) {
          _courses[index] = result;
        }
      });
    }
  }

  static const _weekdayNumbers = {
    'Monday': DateTime.monday,
    'Tuesday': DateTime.tuesday,
    'Wednesday': DateTime.wednesday,
    'Thursday': DateTime.thursday,
    'Friday': DateTime.friday,
    'Saturday': DateTime.saturday,
    'Sunday': DateTime.sunday,
  };

  /// Next weekday-correct occurrence of a class.
  /// Examples:
  /// - Monday 09:00, asked Monday 08:00 -> today 09:00
  /// - Monday 09:00, asked Monday 10:00 -> next Monday 09:00
  /// - Monday 09:00, asked Tuesday 10:00 -> next Monday 09:00
  DateTime? _nextOccurrence(String day, String time) {
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(time);
    final target = _weekdayNumbers[day];
    if (match == null || target == null) return null;

    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final now = DateTime.now();
    var when = DateTime(now.year, now.month, now.day, hour, minute);
    when = when.add(Duration(days: (target - now.weekday + 7) % 7));
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 7));
    }
    return when;
  }

  Future<void> _toggleReminder(int actualIndex) async {
    final course = _courses[actualIndex];

    if (course.reminderOn) {
      await ReminderService.cancel(course.code.hashCode);
    } else {
      final allowed = await ReminderService.ensurePermission();
      if (!mounted) return;
      if (!allowed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Notifications are off. Turn them on in '
              '${ReminderService.permissionInstructions}.',
            ),
          ),
        );
        return;
      }

      final next = _nextOccurrence(course.day, course.time);
      if (next == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Set a valid class time (HH:MM) first.'),
          ),
        );
        return;
      }

      final when = next.subtract(const Duration(minutes: 15));
      await ReminderService.schedule(
        course.code.hashCode,
        course.code,
        '${course.name} starts in 15 minutes',
        when,
      );
    }

    if (!mounted) return;
    setState(() {
      _courses[actualIndex] = _courses[actualIndex].copyWith(
        reminderOn: !course.reminderOn,
      );
    });
  }

  void _showCourseMenu(int index) {
    final course = _courses[index];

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
                _toggleFavorite(index);
                Navigator.pop(sheetContext);
              },
            ),
            ListTile(
              leading: Icon(
                course.enrolled
                    ? Icons.check_circle
                    : Icons.check_circle_outline,
              ),
              title: Text(
                course.enrolled ? 'Mark as not enrolled' : 'Mark as enrolled',
              ),
              onTap: () {
                _toggleEnrolled(index);
                Navigator.pop(sheetContext);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              onTap: () {
                setState(() {
                  _courses.removeAt(index);
                });
                Navigator.pop(sheetContext);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _clearAllFavourites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ClearFavouritesScreen()),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _courses = _courses.map((course) {
          return course.copyWith(isFavorite: false);
        }).toList();

        _favoritesOnly = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All favourites have been cleared.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    int totalCh = 0;

    for (final c in _courses) {
      totalCh += c.creditHours;
    }

    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    final filteredCourses = _courses.where((course) {
      final matchesDay =
          _selectedDay == 'All days' || course.day == _selectedDay;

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
            onPressed: _clearAllFavourites,
          ),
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

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedDay,
                    decoration: const InputDecoration(
                      labelText: 'Filter by day',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    items: _days.map((day) {
                      return DropdownMenuItem(value: day, child: Text(day));
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedDay = value;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                FilterChip(
                  label: const Text('Favourites only'),
                  avatar: const Icon(Icons.star, size: 18),
                  selected: _favoritesOnly,
                  onSelected: (value) {
                    setState(() {
                      _favoritesOnly = value;
                    });
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          Expanded(
            child: filteredCourses.isEmpty
                ? const Center(child: Text('No courses found.'))
                : _isGrid
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          mainAxisExtent: 230,
                        ),
                    itemCount: filteredCourses.length,
                    itemBuilder: (context, index) {
                      final course = filteredCourses[index];
                      final actualIndex = _courses.indexOf(course);

                      return Card(
                        child: InkWell(
                          onTap: () => _openCourseDetail(course),
                          onLongPress: () => _toggleEnrolled(actualIndex),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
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
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${course.day} · ${course.time}',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  course.venue,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
                                  onPressed: () => _toggleFavorite(actualIndex),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: filteredCourses.length,
                    itemBuilder: (context, index) {
                      final course = filteredCourses[index];
                      final actualIndex = _courses.indexOf(course);

                      // Swipe-to-remove is list-only: Dismissible does not
                      // work in a grid view.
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
                                    '${course.code} is enrolled — remove anyway?',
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
                          final removed = _courses.removeAt(actualIndex);
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${removed.code} removed'),
                              action: SnackBarAction(
                                label: 'UNDO',
                                onPressed: () => setState(
                                  () => _courses.insert(actualIndex, removed),
                                ),
                              ),
                            ),
                          );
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
                            '${course.name} · ${course.day}\n'
                            '${course.time} · ${course.venue}',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                ),
                                tooltip: 'Class reminder',
                                onPressed: () => _toggleReminder(actualIndex),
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
                                onPressed: () => _toggleFavorite(actualIndex),
                              ),
                            ],
                          ),
                          onTap: () => _openCourseDetail(course),
                          onLongPress: () => _showCourseMenu(actualIndex),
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
