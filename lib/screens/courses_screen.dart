import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favorites_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  bool _favoritesOnly = false;
  String _selectedDay = 'All';

  final List<String> _days = [
    'All',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  late List<Course> _courses;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses);
  }

  void _toggleFavorite(Course course) {
    final index = _courses.indexOf(course);
    if (index == -1) return;
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  Future<void> _removeCourse(Course course) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Course'),
        content: Text('Are you sure you want to remove ${course.code}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _courses.remove(course));
    }
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (context) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(),
      ),
    );

    if (course == null) return;
    setState(() => _courses.add(course));
  }

  // In-Class Exercise: weekday-correct _nextOccurrence
  // Test examples:
  // 1. Monday 09:00, asked Monday 08:00 -> today (Monday) 09:00
  // 2. Monday 09:00, asked Monday 10:00 -> next Monday 09:00 (+7 days)
  // 3. Tuesday 14:00, asked Thursday 10:00 -> next Tuesday 14:00 (+5 days)
  DateTime? _nextOccurrence(String day, String time) {
    const dayNumbers = {
      'Monday': DateTime.monday,
      'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday,
      'Thursday': DateTime.thursday,
      'Friday': DateTime.friday,
      'Saturday': DateTime.saturday,
      'Sunday': DateTime.sunday,
    };

    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(time);
    if (match == null) return null;

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final upper = time.toUpperCase();
    final startPart = time.split('-').first.toUpperCase();

    if (startPart.contains('PM') && hour < 12) {
      hour += 12;
    } else if (startPart.contains('AM') && hour == 12) {
      hour = 0;
    } else if (!startPart.contains('AM') && !startPart.contains('PM')) {
      if (upper.contains('PM') && hour < 12) {
        final endMatch = time.contains('-')
            ? RegExp(r'(\d{1,2}):(\d{2})').firstMatch(time.split('-')[1])
            : null;
        final endHour =
            endMatch != null ? int.parse(endMatch.group(1)!) : hour;
        final crossesNoon = endHour == 12 && hour < 12;
        if (!crossesNoon) hour += 12;
      } else if (upper.contains('AM') && hour == 12) {
        hour = 0;
      }
    }

    final now = DateTime.now();
    final targetWeekday = dayNumbers[day] ?? now.weekday;
    final daysAhead = (targetWeekday - now.weekday + 7) % 7;

    var when = DateTime(now.year, now.month, now.day + daysAhead, hour, minute);
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 7));
    }
    return when;
  }

  @override
  Widget build(BuildContext context) {
    final shown = _courses.where((c) {
      final matchesFav = !_favoritesOnly || c.isFavorite;
      final matchesDay = _selectedDay == 'All' || c.day == _selectedDay;
      return matchesFav && matchesDay;
    }).toList();

    final Map<String, int> dayMap = {
      'Monday': 1,
      'Tuesday': 2,
      'Wednesday': 3,
      'Thursday': 4,
      'Friday': 5,
      'Saturday': 6,
      'Sunday': 7,
    };
    shown.sort((a, b) => (dayMap[a.day] ?? 99).compareTo(dayMap[b.day] ?? 99));

    final totalCh = shown.fold<int>(0, (sum, c) => sum + c.creditHours);
    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.star_border),
            tooltip: 'Clear Favorites',
            onPressed: () async {
              final confirm = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) => const ClearFavoritesScreen(),
                ),
              );
              if (confirm == true) {
                setState(() {
                  for (int i = 0; i < _courses.length; i++) {
                    _courses[i] = _courses[i].copyWith(isFavorite: false);
                  }
                });
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Course',
            onPressed: _addCourse,
          ),
          IconButton(
            icon: Icon(_isGrid ? Icons.list : Icons.grid_on),
            tooltip: 'Toggle view',
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${shown.length} courses · $totalCh credit hours\nEnrolled: $enrolledCh CH',
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                FilterChip(
                  avatar: Icon(
                    _favoritesOnly ? Icons.star : Icons.star_border,
                    size: 18,
                    color: _favoritesOnly ? Colors.amber : null,
                  ),
                  label: const Text('★ Favourites only'),
                  selected: _favoritesOnly,
                  onSelected: (selected) =>
                      setState(() => _favoritesOnly = selected),
                ),
                const SizedBox(width: 8),
                const Text('|', style: TextStyle(color: Colors.grey)),
                const SizedBox(width: 8),
                ..._days.map((day) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(day),
                      selected: _selectedDay == day,
                      onSelected: (selected) {
                        if (selected) setState(() => _selectedDay = day);
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),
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
                : shown.isEmpty
                    ? const Center(child: Text('No classes! Alhamdulillah :)'))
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
                                child: InkWell(
                                  onTap: () async {
                                    final result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            CourseDetailScreen(course: course),
                                      ),
                                    );
                                    if (result == true) {
                                      setState(() => _courses.remove(course));
                                    } else if (result is Course) {
                                      setState(() {
                                        final idx = _courses.indexOf(course);
                                        if (idx != -1) _courses[idx] = result;
                                      });
                                    }
                                  },
                                  onLongPress: () => _removeCourse(course),
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          course.enrolled
                                              ? Icons.check_circle
                                              : course.icon,
                                          size: 40,
                                          color: course.enrolled
                                              ? Colors.green
                                              : null,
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
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: shown.length,
                            itemBuilder: (context, index) {
                              final course = shown[index];
                              return Dismissible(
                                key: ValueKey('${course.code}_${course.day}'),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  color: Colors.red.shade400,
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 24),
                                  child: const Icon(
                                    Icons.delete,
                                    color: Colors.white,
                                  ),
                                ),
                                confirmDismiss: (_) async {
                                  if (!course.enrolled) return true;
                                  return await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text(
                                            'Remove enrolled course?',
                                          ),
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
                                  final originalIndex =
                                      _courses.indexOf(course);
                                  final removed =
                                      _courses.removeAt(originalIndex);
                                  setState(() {});
                                  ScaffoldMessenger.of(context)
                                      .clearSnackBars();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('${removed.code} removed'),
                                      action: SnackBarAction(
                                        label: 'UNDO',
                                        onPressed: () => setState(() {
                                          final insertAt = originalIndex.clamp(
                                            0,
                                            _courses.length,
                                          );
                                          _courses.insert(insertAt, removed);
                                        }),
                                      ),
                                    ),
                                  );
                                },
                                child: ListTile(
                                  tileColor: index.isOdd
                                      ? Colors.black.withValues(alpha: 0.03)
                                      : null,
                                  leading: CircleAvatar(
                                    backgroundColor: course.enrolled
                                        ? Colors.green.shade100
                                        : Theme.of(context)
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
                                    '${course.day} ${course.time} · ${course.venue}\nInstructor: ${course.instructor ?? 'TBA'}',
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
                                        onPressed: () async {
                                          final notifId =
                                              '${course.code}_${course.day}'
                                                      .hashCode &
                                                  0x7fffffff;
                                          if (course.reminderOn) {
                                            await ReminderService.cancel(
                                                notifId);
                                          } else {
                                            final next = _nextOccurrence(
                                              course.day,
                                              course.time,
                                            );
                                            if (next == null) return;
                                            final when = next.subtract(
                                              const Duration(minutes: 15),
                                            );
                                            await ReminderService.schedule(
                                              notifId,
                                              course.code,
                                              '${course.name} starts in 15 minutes',
                                              when,
                                            );
                                          }
                                          if (!mounted) return;
                                          final idx = _courses.indexOf(course);
                                          if (idx != -1) {
                                            setState(() => _courses[idx] =
                                                _courses[idx].copyWith(
                                              reminderOn: !course.reminderOn,
                                            ));
                                          }
                                        },
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          course.isFavorite
                                              ? Icons.star
                                              : Icons.star_border,
                                        ),
                                        color: course.isFavorite
                                            ? Colors.amber
                                            : null,
                                        onPressed: () =>
                                            _toggleFavorite(course),
                                      ),
                                    ],
                                  ),
                                  onTap: () async {
                                    final result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            CourseDetailScreen(course: course),
                                      ),
                                    );
                                    if (result == true) {
                                      setState(() => _courses.remove(course));
                                    } else if (result is Course) {
                                      setState(() {
                                        final idx = _courses.indexOf(course);
                                        if (idx != -1) _courses[idx] = result;
                                      });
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
                                            title:
                                                const Text('Toggle favourite'),
                                            onTap: () {
                                              _toggleFavorite(course);
                                              Navigator.pop(context);
                                            },
                                          ),
                                          ListTile(
                                            leading: const Icon(Icons.delete),
                                            title: const Text('Remove'),
                                            onTap: () {
                                              setState(() =>
                                                  _courses.remove(course));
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