import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/courses.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favourites_confirmation_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late List<Course> _courses;

  //assignment 3
  String _selectedDay = 'All';
  bool _showFavouritesOnly = false;
  static const List<String> _days = [
    'All',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses); // Our own copy, safe to change
  }

  List<Course> get _filteredCourses {
    return _courses.where((course) {
      final matchesDay = _selectedDay == 'All' || course.day == _selectedDay;
      final matchesFavourite = !_showFavouritesOnly || course.isFavorite;
      return matchesDay && matchesFavourite;
    }).toList();
  }

  void _toggleFavorite(int index) {
    final targetCourse = _filteredCourses[index];
    final courseIndex = _courses.indexWhere((c) => c.code == targetCourse.code);

    if (courseIndex == -1) return;

    setState(() {
      _courses[courseIndex] = _courses[courseIndex].copyWith(
        isFavorite: !_courses[courseIndex].isFavorite,
      );
    });
  }

  void _toggleEnrolled(int index) {
    final targetCourse = _filteredCourses[index];
    final courseIndex = _courses.indexWhere((c) => c.code == targetCourse.code);

    if (courseIndex == -1) return;

    setState(() {
      _courses[courseIndex] = _courses[courseIndex].copyWith(
        enrolled: !_courses[courseIndex].enrolled,
      );
    });
  }

  Future<void> _clearAllFavourites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => const ClearFavouritesConfirmationScreen(),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _courses = _courses
          .map((course) => course.copyWith(isFavorite: false))
          .toList();
    });
  }

  Future<void> _removeCourse(Course course) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Remove Course'),
          content: Text('Are you sure you want to remove ${course.code}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      setState(() {
        _courses.removeWhere((c) => c.code == course.code);
      });
    }
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => AddCourseDialog(
        existingCourses: _courses.map((c) => c.code).toList(),
      ),
    );
    if (course == null) return; // the user cancelled, so do nothing
    setState(() => _courses.add(course));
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
    // crude: if that time already passed today -> tomorrow
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    return when;
  }

  bool _isGrid = false;

  @override
  Widget build(BuildContext context) {
    num totalCh = 0;
    for (final c in _courses) {
      totalCh += c.creditHours;
    }

    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    return Scaffold(
      appBar: AppBar(
        title: Text('My Courses · $totalCh CH'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _addCourse),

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
              child: Text(
                '${_courses.length} courses  .  $totalCh credit hours \n'
                'Enrolled: $enrolledCh CH',
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: OutlinedButton.icon(
                onPressed: _clearAllFavourites,
                icon: const Icon(Icons.star_border),
                label: const Text('Clear all favourites'),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Row(
              children: [
                DropdownButton<String>(
                  value: _selectedDay,
                  items: _days
                      .map(
                        (day) => DropdownMenuItem<String>(
                          value: day,
                          child: Text(day),
                        ),
                      )
                      .toList(),
                  onChanged: (String? value) {
                    if (value == null) return;
                    setState(() {
                      _selectedDay = value;
                    });
                  },
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: const Text('★ Favourites'),
                  selected: _showFavouritesOnly,
                  onSelected: (bool selected) {
                    setState(() {
                      _showFavouritesOnly = selected;
                    });
                  },
                ),
              ],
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
                    itemCount: _filteredCourses.length,
                    itemBuilder: (context, index) {
                      final course = _filteredCourses[index];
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
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _filteredCourses.length,
                    itemBuilder: (context, index) {
                      final course = _filteredCourses[index];

                      // Swipe-remove is for the list view only; the grid view does not use Dismissible.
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
                          final removed = _courses.removeAt(index);
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${removed.code} removed'),
                              action: SnackBarAction(
                                label: 'UNDO',
                                onPressed: () => setState(
                                  () => _courses.insert(index, removed),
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
                              course.enrolled ? Icons.check : course.icon,
                              color: course.enrolled
                                  ? Colors.green
                                  : Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
                            ),
                          ),
                          title: Text(course.code),
                          subtitle: Text('${course.name} . ${course.day}'),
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
                                  final courseIndex = _courses.indexWhere(
                                    (item) => item.code == course.code,
                                  );
                                  if (courseIndex == -1) return;

                                  if (course.reminderOn) {
                                    await ReminderService.cancel(
                                      course.code.hashCode,
                                    );
                                  } else {
                                    final allowed =
                                        await ReminderService.notificationsAllowed();
                                    if (!context.mounted) return;
                                    if (!allowed) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Enable notifications in Settings > Apps > Campus Buddy KICT > Notifications (Android) or Settings > Notifications > Campus Buddy KICT (iPhone).',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    final when =
                                        _nextOccurrence(course.day, course.time)
                                            .subtract(
                                              const Duration(minutes: 15),
                                            );
                                    await ReminderService.schedule(
                                      course.code.hashCode,
                                      course.code,
                                      '${course.name} starts in 15 minutes',
                                      when,
                                    );
                                  }

                                  if (!mounted) return;
                                  setState(() {
                                    _courses[courseIndex] = _courses[courseIndex]
                                        .copyWith(
                                          reminderOn: !course.reminderOn,
                                        );
                                  });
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
                                onPressed: () => _toggleFavorite(index),
                              ),
                            ],
                          ),
                          onTap: () async {
                            final result = await Navigator.push<Object?>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    CourseDetailScreen(course: course),
                              ),
                            );

                            if (result is Course && mounted) {
                              setState(() {
                                final courseIndex = _courses.indexWhere(
                                  (item) => item.code == course.code,
                                );
                                if (courseIndex != -1) {
                                  _courses[courseIndex] = result;
                                }
                              });
                            } else if (result == true && mounted) {
                              setState(() {
                                _courses.removeWhere(
                                  (c) => c.code == course.code,
                                );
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
