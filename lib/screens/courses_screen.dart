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

  Future<void> _clearAllFavourites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const ClearFavouritesScreen()),
    );

    if (!mounted) return;

    if (confirmed == true) {
      setState(() {
        for (int i = 0; i < _courses.length; i++) {
          _courses[i] = _courses[i].copyWith(isFavorite: false);
        }
      });
    }
  }

  void _toggleEnrolled(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
  }

  Future<void> _deleteCourse(Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Course'),
        content: Text('Are you sure you want to delete ${course.code}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      _courses.remove(course);
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );

    if (!mounted || course == null) return;

    setState(() {
      _courses.add(course);
    });
  }

  Future<void> _openCourseDetails(Course course) async {
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (context) => CourseDetailScreen(course: course),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      setState(() {
        _courses.remove(course);
      });
    } else if (result is Course) {
      setState(() {
        final index = _courses.indexOf(course);

        if (index != -1) {
          _courses[index] = result;
        }
      });
    }
  }

  bool _isGrid = false;
  String _selectedDay = 'All';
  bool _favoritesOnly = false;

  DateTime _nextOccurrence(String day, String time) {
    final dayMap = {
      'Monday': DateTime.monday,
      'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday,
      'Thursday': DateTime.thursday,
      'Friday': DateTime.friday,
      'Saturday': DateTime.saturday,
      'Sunday': DateTime.sunday,
    };

    final parts = time.split('–').first.trim().split(':');
    final now = DateTime.now();

    final targetDay = dayMap[day]!;
    final daysUntil = (targetDay - now.weekday + 7) % 7;

    var when = DateTime(
      now.year,
      now.month,
      now.day + daysUntil,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 7));
    }

    return when;
  }
  // Test 1: Monday 09:00, asked Monday 08:00
  // Expected: Today (Monday) at 09:00.

  // Test 2: Monday 09:00, asked Monday 10:00
  // Expected: Next Monday at 09:00.

  // Test 3: Thursday 14:00, asked Tuesday 10:00
  // Expected: This Thursday at 14:00.

  @override
  Widget build(BuildContext context) {
    int totalCh = 0;
    for (final c in _courses) {
      totalCh = totalCh + c.creditHours;
    }

    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    final dayOrder = {
      'Monday': 1,
      'Tuesday': 2,
      'Wednesday': 3,
      'Thursday': 4,
      'Friday': 5,
      'Saturday': 6,
      'Sunday': 7,
    };

    final filteredCourses = _courses.where((course) {
      // First filter: selected day
      final matchesDay = _selectedDay == 'All' || course.day == _selectedDay;

      // Second filter: favourites only
      final matchesFavorite = !_favoritesOnly || course.isFavorite;

      // Both conditions must be satisfied
      return matchesDay && matchesFavorite;
    }).toList();

    // Sort the filtered courses by day
    filteredCourses.sort((a, b) {
      return (dayOrder[a.day] ?? 8).compareTo(dayOrder[b.day] ?? 8);
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _addCourse),
          IconButton(
            icon: Icon(_isGrid ? Icons.view_list : Icons.grid_on),
            tooltip: _isGrid ? 'List view' : 'Grid view',
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),

          IconButton(
            icon: const Icon(Icons.star_outline),
            tooltip: 'Clear All Favourites',
            onPressed: _clearAllFavourites,
          ),
        ],
      ),
      body: Column(
        children: [
          // to display total courses and credit hours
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
            child: DropdownButtonFormField<String>(
              initialValue: _selectedDay,
              decoration: const InputDecoration(
                labelText: 'Filter by day',
                border: OutlineInputBorder(),
              ),
              items:
                  [
                    'All',
                    'Monday',
                    'Tuesday',
                    'Wednesday',
                    'Thursday',
                    'Friday',
                  ].map((day) {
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

          const SizedBox(height: 8),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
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

          Expanded(
            // child: filteredCourses.isEmpty
            //     ? const Center(child: Text('No classes! Alhamdulillah :)'))

            child:
                filteredCourses
                    .isEmpty //trying out the no course, add course button. for homework assignment 7
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No courses — add one below'),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _addCourse,
                          child: const Text('Add Course'),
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
                    // itemCount: sortedCourses.length,
                    itemCount:
                        filteredCourses.length, //to filter courses based on day
                    itemBuilder: (context, index) {
                      final course = filteredCourses[index];

                      return Card(
                        child: InkWell(
                          onTap: () => _openCourseDetails(course),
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
                        ),
                      );
                    },
                  )
                // : ListView.builder(
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: filteredCourses.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final moved = _courses.removeAt(oldIndex);
                        _courses.insert(newIndex, moved);
                      });
                    },
                    // itemBuilder: (context, index) {
                    //   final course = filteredCourses[index];

                    //   return ListTile(
                    itemBuilder: (context, index) {
                      final course = filteredCourses[index];

                      return Dismissible(
                        key: ValueKey(course.code),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red.shade400,
                          alignment: Alignment.centerRight,
                          // padding: const EdgeInsets.symmetric(horizontal: 20),
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),

                        confirmDismiss: (_) async {
                          if (!course.enrolled) {
                            return true; // not enrolled -> just remove it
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
                              false; // dialog closed by tapping outside -> treat as "Keep"
                        },

                        onDismissed: (_) {
                          final removed = _courses.removeAt(
                            index,
                          ); // remember WHAT you removed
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
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,

                            child: Icon(
                              course.icon,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            ),
                          ),

                          title: Text(course.code),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(course.name),
                              Text(
                                '${course.day.substring(0, 3)} ${course.time} · ${course.venue}',
                              ),
                              Text('${course.creditHours} Credit Hours'),
                              Text('Instructor: ${course.instructor ?? 'TBA'}'),
                            ],
                          ),

                          // trailing: IconButton(
                          //   tooltip: 'Favourite',
                          //   icon: Icon(
                          //     course.isFavorite
                          //         ? Icons.star
                          //         : Icons.star_border,
                          //     color: course.isFavorite ? Colors.amber : null,
                          //   ),
                          //   onPressed: () =>
                          //       _toggleFavorite(_courses.indexOf(course)),
                          // ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Favourite',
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

                              // IconButton(
                              //   tooltip: 'Class reminder',
                              //   icon: Icon(
                              //     course.reminderOn
                              //         ? Icons.notifications_active
                              //         : Icons.notifications_none,
                              //   ),
                              //   onPressed: () {},
                              // ),
                              IconButton(
                                tooltip: 'Class reminder',
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                ),
                                onPressed: () async {
                                  // Assignment 8 — Permission-denied UX
                                  if (!course.reminderOn &&
                                      !await ReminderService.hasPermission()) {
                                    if (!mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Notifications are disabled. Go to Settings → Apps → '
                                          'Campus Buddy KICT → Notifications to enable them.',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  
                                  if (course.reminderOn) {
                                    await ReminderService.cancel(
                                      course.code.hashCode,
                                    );
                                  } else {
                                    final when = _nextOccurrence(
                                      course.day,
                                      course.time,
                                    ).subtract(const Duration(minutes: 15));

                                    // print('Reminder scheduled for: $when'); Only for testing purpose

                                    await ReminderService.schedule(
                                      course.code.hashCode,
                                      course.code,
                                      '${course.name} starts in 15 minutes',
                                      when,
                                    );
                                  }

                                  if (!mounted) return;

                                  setState(() {
                                    final index = _courses.indexOf(course);

                                    if (index != -1) {
                                      _courses[index] = _courses[index]
                                          .copyWith(
                                            reminderOn: !course.reminderOn,
                                          );
                                    }
                                  });
                                },
                              ),
                            ],
                          ),

                          // onTap: () => _toggleEnrolled(_courses.indexOf(course)),
                          onTap: () => _openCourseDetails(course),

                          //Long press action to delete a course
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
                                      Navigator.pop(context); // close the menu
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.delete),
                                    title: const Text('Remove'),
                                    onTap: () {
                                      _courses.removeAt(index);
                                      setState(() {});
                                      Navigator.pop(context); // close the menu
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),

                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,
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
