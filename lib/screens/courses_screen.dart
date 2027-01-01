import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/clear_fav_confirmation.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  bool _favoritesOnly = false;
  bool _loading = true;

  List<Course> _courses = [];

  @override
  void initState() {
    super.initState();
    _initCoursesAndReminders();
  }

  Future<void> _initCoursesAndReminders() async {
    final loaded = await NotesDb.instance.loadOrSeedCourses();
    if (!mounted) return;
    setState(() {
      _courses = loaded;
      _loading = false;
    });

    final allowed = await ReminderService.areNotificationsEnabled();
    if (!allowed) return;

    for (final c in loaded) {
      if (!c.reminderOn) continue;
      final when = _nextOccurrence(c.day, c.time).subtract(
        const Duration(minutes: 15),
      );
      await ReminderService.schedule(
        c.code.hashCode,
        c.code,
        '${c.name} starts in 15 minutes',
        when,
      );
    }
  }

  Future<void> _toggleFavorite(int index) async {
    final updated = _courses[index].copyWith(
      isFavourite: !_courses[index].isFavourite,
    );
    setState(() => _courses[index] = updated);
    await NotesDb.instance.upsertCourse(updated);
  }

  Future<void> _toggleEnrolled(int index) async {
    final updated = _courses[index].copyWith(
      enrolled: !_courses[index].enrolled,
    );
    setState(() => _courses[index] = updated);
    await NotesDb.instance.upsertCourse(updated);
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(),
      ),
    );
    if (course == null) return;
    setState(() => _courses.add(course));
    await NotesDb.instance.upsertCourse(course);
  }

  DateTime _nextOccurrence(String day, String time) {
    // Test examples:
    // 1. "Monday 09:00, asked Monday 08:00 -> today 09:00"
    // 2. "Monday 09:00, asked Monday 10:00 -> next Monday 09:00"
    // 3. "Friday 14:00, asked Tuesday 10:00 -> Friday 14:00 (3 days later)"
    const weekdayMap = <String, int>{
      'monday': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'friday': DateTime.friday,
      'saturday': DateTime.saturday,
      'sunday': DateTime.sunday,
    };

    final now = DateTime.now();
    final targetWeekday = weekdayMap[day.trim().toLowerCase()] ?? now.weekday;

    final start = time.split('-').first.trim();
    final int hour;
    final int minute;
    if (start.contains(':')) {
      final parts = start.split(':');
      hour = int.parse(parts[0]);
      minute = int.parse(parts[1]);
    } else {
      final digits = start.padLeft(4, '0');
      hour = int.parse(digits.substring(0, 2));
      minute = int.parse(digits.substring(2, 4));
    }

    final daysAhead = (targetWeekday - now.weekday) % 7;
    var candidate = DateTime(
      now.year,
      now.month,
      now.day + daysAhead,
      hour,
      minute,
    );

    if (daysAhead == 0 && !candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 7));
    }
    return candidate;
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

    final displayedCourses = _favoritesOnly
        ? _courses.where((c) => c.isFavourite).toList()
        : _courses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Clear all favourites',
            onPressed: () async {
              final confirm = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) => const ClearConfirmScreen(),
                ),
              );

              if (confirm == true) {
                final cleared =
                    _courses.map((c) => c.copyWith(isFavourite: false)).toList();
                setState(() => _courses = cleared);
                for (final c in cleared) {
                  await NotesDb.instance.upsertCourse(c);
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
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
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Card(
                  margin: const EdgeInsets.all(12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '${_courses.length} courses • $totalCh credit hours\n'
                      'Enrolled: $enrolledCh CH',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('★ Favourites only'),
                        selected: _favoritesOnly,
                        onSelected: (bool selected) {
                          setState(() {
                            _favoritesOnly = selected;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _courses.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('No courses - add one below'),
                              const SizedBox(height: 12),
                              FilledButton.icon(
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
                                childAspectRatio: 1.2,
                              ),
                              itemCount: displayedCourses.length,
                              itemBuilder: (context, index) {
                                final course = displayedCourses[index];
                                return Card(
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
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
                          : ReorderableListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: displayedCourses.length,
                              onReorder: (oldIndex, newIndex) {
                                setState(() {
                                  if (newIndex > oldIndex) {
                                    newIndex -= 1;
                                  }
                                  final moved = _courses.removeAt(oldIndex);
                                  _courses.insert(newIndex, moved);
                                });
                              },
                              itemBuilder: (context, index) {
                                final course = displayedCourses[index];
                                final originalIndex = _courses.indexOf(course);

                                final dayShort = course.day.substring(0, 3);
                                final instructorName =
                                    course.instructor ?? 'TBA';
                                final subtitleText =
                                    '$dayShort ${course.time} • ${course.venue} • $instructorName';

                                return Dismissible(
                                  key: ValueKey(course.code),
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
                                    if (!course.enrolled) {
                                      return true;
                                    }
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
                                                onPressed: () => Navigator.pop(
                                                  context,
                                                  false,
                                                ),
                                                child: const Text('Keep'),
                                              ),
                                              FilledButton(
                                                onPressed: () => Navigator.pop(
                                                  context,
                                                  true,
                                                ),
                                                child: const Text('Remove'),
                                              ),
                                            ],
                                          ),
                                        ) ??
                                        false;
                                  },
                                  onDismissed: (direction) async {
                                    final removed =
                                        _courses.removeAt(originalIndex);
                                    setState(() {});
                                    await NotesDb.instance
                                        .deleteCourse(removed.code);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('${removed.code} removed'),
                                        action: SnackBarAction(
                                          label: 'UNDO',
                                          onPressed: () async {
                                            setState(
                                              () => _courses.insert(
                                                originalIndex,
                                                removed,
                                              ),
                                            );
                                            await NotesDb.instance
                                                .upsertCourse(removed);
                                          },
                                        ),
                                      ),
                                    );
                                  },
                                  child: ListTile(
                                    tileColor: index.isOdd
                                        ? Colors.black.withValues(alpha: 0.03)
                                        : null,
                                    leading: InkWell(
                                      onTap: () => _toggleEnrolled(originalIndex),
                                      child: CircleAvatar(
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
                                    subtitle: Text(subtitleText),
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
                                              if (!context.mounted) return;
                                              final updated =
                                                  _courses[originalIndex]
                                                      .copyWith(
                                                reminderOn: false,
                                              );
                                              setState(() {
                                                _courses[originalIndex] =
                                                    updated;
                                              });
                                              await NotesDb.instance
                                                  .upsertCourse(updated);
                                              return;
                                            }

                                            final allowed = await ReminderService
                                                .areNotificationsEnabled();
                                            if (!allowed) {
                                              if (!context.mounted) return;
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Notifications are off. Android: Settings -> Apps -> Campus Buddy KICT -> Notifications; iPhone: Settings -> Notifications -> Campus Buddy KICT',
                                                  ),
                                                ),
                                              );
                                              return;
                                            }

                                            final when = _nextOccurrence(
                                              course.day,
                                              course.time,
                                            ).subtract(
                                              const Duration(minutes: 15),
                                            );
                                            await ReminderService.schedule(
                                              course.code.hashCode,
                                              course.code,
                                              '${course.name} starts in 15 minutes',
                                              when,
                                            );
                                            if (!context.mounted) return;
                                            final updated =
                                                _courses[originalIndex].copyWith(
                                              reminderOn: true,
                                            );
                                            setState(() {
                                              _courses[originalIndex] = updated;
                                            });
                                            await NotesDb.instance
                                                .upsertCourse(updated);
                                          },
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
                                          onPressed: () =>
                                              _toggleFavorite(originalIndex),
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
                                        setState(
                                          () =>
                                              _courses.removeAt(originalIndex),
                                        );
                                        await NotesDb.instance
                                            .deleteCourse(course.code);
                                      } else if (result is Course) {
                                        setState(() {
                                          _courses[originalIndex] = result;
                                        });
                                        await NotesDb.instance
                                            .upsertCourse(result);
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
                                              title: const Text(
                                                'Toggle favourite',
                                              ),
                                              onTap: () {
                                                _toggleFavorite(originalIndex);
                                                Navigator.pop(context);
                                              },
                                            ),
                                            ListTile(
                                              leading: const Icon(Icons.delete),
                                              title: const Text('Remove'),
                                              onTap: () async {
                                                final removed = _courses
                                                    .removeAt(originalIndex);
                                                setState(() {});
                                                await NotesDb.instance
                                                    .deleteCourse(removed.code);
                                                if (!context.mounted) return;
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