import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favourites_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'dart:io';
import 'package:campus_buddy_kict/services/notes_db.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  List<Course> _courses = [];

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    final loaded = await NotesDb.instance.loadCourses(sampleCourses);
    if (!mounted) return;
    setState(() => _courses = loaded);
  }
  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(isFavorite: !_courses[index].isFavorite);
    });
    NotesDb.instance.updateCourse(_courses[index]);
  }

  void _toggleEnrolled(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(enrolled: !_courses[index].enrolled);
    });
    NotesDb.instance.updateCourse(_courses[index]);
  }

  // State for the FilterChip
  bool _showFavoritesOnly = false; 

  // The confirmation dialog and removal
  Future<void> _removeCourse(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Are you sure?'),
        content: const Text('Do you want to remove this course?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), // pop with false
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true), // pop with true
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final removed = _courses[index];
      setState(() {
        _courses.removeAt(index);
      });
      if (removed.reminderOn) {
        await ReminderService.cancel(removed.code.hashCode);
      }
      await NotesDb.instance.deleteCourse(removed.code);
    }
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => const AddCourseDialog(),
    );
    
    if (course == null) return; // The user cancelled, so do nothing
    
    setState(() => _courses.add(course));
    await NotesDb.instance.insertCourse(course);
  }

  // Test examples:
  // 1. Monday 09:00, asked Monday 08:00 -> today (Monday) 09:00
  // 2. Monday 09:00, asked Monday 10:00 -> next Monday (+7 days) 09:00
  // 3. Monday 14:00, asked Friday 10:00 -> next Monday (+3 days) 14:00
  DateTime _nextOccurrence(String day, String time) {
    const days = {
      'Monday': DateTime.monday,
      'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday,
      'Thursday': DateTime.thursday,
      'Friday': DateTime.friday,
      'Saturday': DateTime.saturday,
      'Sunday': DateTime.sunday,
    };

    final parts = time.split(':');
    final now = DateTime.now();
    final targetWeekday = days[day] ?? now.weekday;

    // 0 if today is the target day, otherwise 1..6 days ahead
    final daysAhead = (targetWeekday - now.weekday + 7) % 7;

    var when = DateTime(
      now.year,
      now.month,
      now.day + daysAhead,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    // If the class is today but its time already passed, schedule next week
    if (daysAhead == 0 && !when.isAfter(now)) {
      when = when.add(const Duration(days: 7));
    }
    return when;
  }

  Widget build(BuildContext context) {
    // 1. Map days to numbers for sorting[cite: 9]
    final dayOrder = {'Monday': 1, 'Tuesday': 2, 'Wednesday': 3, 'Thursday': 4, 'Friday': 5};
    
    // 2. Create a sorted copy of the courses
    final sortedCourses = sampleCourses.toList()..sort((a, b) {
      return (dayOrder[a.day] ?? 6).compareTo(dayOrder[b.day] ?? 6);
    });

    // 3. Count credit hours based on the new list
    int totalCh = 0;
    for (final c in _courses) {
      totalCh += c.creditHours;
    }
    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    final displayedCourses = _showFavoritesOnly 
        ? _courses.where((c) => c.isFavorite).toList() 
        : _courses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _addCourse,
          ),
          IconButton(
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list),
            tooltip: 'Grid view',
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
          IconButton(
            icon: const Icon(Icons.star_border_outlined),
            tooltip: 'Clear all favourites',
            onPressed: () async {
              final confirm = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) => const ClearFavouritesScreen(),
                ),
              );

              if (confirm == true) {
                final updated = <Course>[];
                setState(() {
                  for (int i = 0; i < _courses.length; i++) {
                    if (_courses[i].isFavorite) {
                      _courses[i] = _courses[i].copyWith(isFavorite: false);
                      updated.add(_courses[i]);
                    }
                  }
                });
                for (final c in updated) {
                  await NotesDb.instance.updateCourse(c);
                }
              }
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
                '${_courses.length} courses | $totalCh credit hours\n'
                'Enrolled: $enrolledCh CH', // CHANGED: Added the second line
                textAlign: TextAlign.center, // Optional: keeps it centered nicely
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('★ Favourites only'),
                  selected: _showFavoritesOnly,
                  onSelected: (val) {
                    setState(() => _showFavoritesOnly = val);
                  },
                ),
              ],
            ),
          ),

          Expanded(
            // Empty state when all courses are removed
            child: _courses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.menu_book_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No courses - add one below',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _addCourse,
                          icon: const Icon(Icons.add),
                          label: const Text('Add course'),
                        ),
                      ],
                    ),
                  )
                : _isGrid
                  // Swipe-to-remove stays in list view only (Dismissible does not work well in a grid)
                  ? GridView.builder(
                      padding: const EdgeInsets.all(8),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                      ),
                      itemCount: _courses.length, // Updated to use the sorted list
                      itemBuilder: (context, index) {
                        final course = _courses[index]; 
                        return Card(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(course.icon, size: 40),
                                const SizedBox(height: 8),
                                Text(course.code, style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(course.name, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                        );
                      },
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      // Use the length of the filtered list
                      itemCount: displayedCourses.length, 
                      itemBuilder: (context, index) {
                  
                  // Grab the course from the filtered view
                        final course = displayedCourses[index]; 
                  
                  // Find the real index in the main list so toggles/deletes apply to the correct item
                        final actualIndex = _courses.indexOf(course); 

                        return Dismissible(
                          key: ValueKey(course.code),
                          direction: DismissDirection.endToStart, // swipe right -> left only
                          background: Container(
                            color: Colors.red.shade400, // revealed behind the row
                            alignment: Alignment.centerRight,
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
                                    content: Text('${course.code} is enrolled — remove anyway?'),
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
                                false; // dialog closed by tapping outside -> treat as "Keep"
                          },
                          onDismissed: (_) {
                            final removed = _courses.removeAt(actualIndex);
                            setState(() {});
                            if (removed.reminderOn) {
                              ReminderService.cancel(removed.code.hashCode);
                            }
                            NotesDb.instance.deleteCourse(removed.code);

                            ScaffoldMessenger.of(context)
                              ..clearSnackBars()
                              ..showSnackBar(SnackBar(
                                content: Text('${removed.code} removed'),
                                action: SnackBarAction(
                                  label: 'UNDO',
                                  onPressed: () {
                                    setState(() => _courses.insert(actualIndex, removed));
                                    NotesDb.instance.insertCourse(removed);
                                    if (removed.reminderOn) {
                                      ReminderService.restoreCourseReminders([removed]);
                                    }
                                  },
                                ),
                              ));
                          },

                          child: ListTile(
                            onTap: () async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CourseDetailScreen(course: course), 
                                ),
                              );
                              if (result == true) {
                                setState(() => _courses.remove(course));
                                if (course.reminderOn) {
                                  await ReminderService.cancel(course.code.hashCode);
                                }
                                await NotesDb.instance.deleteCourse(course.code);
                              } else if (result is Course) {
                                setState(() {
                                  _courses[actualIndex] = result;
                                });
                                await NotesDb.instance.updateCourse(result);
                              }
                            },
                
                            onLongPress: () => showModalBottomSheet(
                              context: context,
                              builder: (context) => SafeArea(
                                child: Column(mainAxisSize: MainAxisSize.min, children: [
                                  ListTile(
                                    leading: const Icon(Icons.star),
                                    title: const Text('Toggle favourite'),
                                    onTap: () {
                                      _toggleFavorite(actualIndex);
                                      Navigator.pop(context);
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.delete),
                                    title: const Text('Remove'),
                                    onTap: () {
                                      final removed = _courses.removeAt(actualIndex);
                                      setState(() {});
                                      if (removed.reminderOn) {
                                        ReminderService.cancel(removed.code.hashCode);
                                      }
                                      NotesDb.instance.deleteCourse(removed.code);
                                      Navigator.pop(context);
                                    },
                                  ),
                                ]),
                              ),
                            ),

                            tileColor: index.isOdd ? Colors.black.withValues(alpha: 0.03) : null,
                            leading: CircleAvatar(
                              backgroundColor: course.enrolled 
                                  ? Colors.green.withOpacity(0.2) 
                                  : Theme.of(context).colorScheme.primaryContainer,
                              child: Icon(
                                course.enrolled ? Icons.check_circle : course.icon, 
                                color: course.enrolled 
                                    ? Colors.green 
                                    : Theme.of(context).colorScheme.onPrimaryContainer,
                              ),
                            ),
                            title: Text(course.code, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${course.name} | ${course.day}'),
                                Text('${course.creditHours} CH'),
                                Text(course.venue),
                                Text(course.instructor ?? 'TBA'),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min, // <- ADD
                              children: [ // <- ADD
                                IconButton(
                                  icon: Icon(
                                    course.reminderOn
                                        ? Icons.notifications_active
                                        : Icons.notifications_none,
                                  ),
                                  onPressed: () async {
                                    if (course.reminderOn) {
                                      await ReminderService.cancel(course.code.hashCode);
                                    } else {
                                      // <-- ADD THIS BLOCK HERE (inside else, before scheduling)
                                      final allowed = await ReminderService.hasPermission();
                                      if (!allowed) {
                                        if (!context.mounted) return;
                                        final path = Platform.isIOS
                                            ? 'Settings -> Notifications -> Campus Buddy KICT'
                                            : 'Settings -> Apps -> Campus Buddy KICT -> Notifications';
                                        ScaffoldMessenger.of(context)
                                          ..clearSnackBars()
                                          ..showSnackBar(
                                            SnackBar(content: Text('Notifications are off. Enable in $path')),
                                          );
                                        return;
                                      }

                                      if (course.time.isEmpty) return;
                                      final when = _nextOccurrence(course.day, course.time)
                                          .subtract(const Duration(minutes: 15));
                                      await ReminderService.schedule(
                                        course.code.hashCode,
                                        course.code,
                                        '${course.name} starts in 15 minutes',
                                        when,
                                      );
                                    }
                                    setState(() => _courses[actualIndex] =
                                        _courses[actualIndex].copyWith(reminderOn: !course.reminderOn));
                                    await NotesDb.instance.updateCourse(_courses[actualIndex]);
                                  },
                                ),
                                IconButton(
                                  icon: Icon(course.isFavorite ? Icons.star : Icons.star_border
                                  ),
                                  color: course.isFavorite ? Colors.amber : null,
                                  onPressed: () => _toggleFavorite(actualIndex), // Use actualIndex
                                ),
                              ],                   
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