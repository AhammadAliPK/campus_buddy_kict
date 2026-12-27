import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirmation_screen.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _favoritesOnly = false;
  bool _isGrid = false;

  List<Course> _courses = [];
  bool _loading = true;

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
    NotesDb.instance.updateCourse(_courses[index]);
  }

  void _toggleEnrolled(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
    NotesDb.instance.updateCourse(_courses[index]);
  }

  Future<void> _clearAllFavorites() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ConfirmationScreen()),
    );

    if (!mounted) return;

    if (result == true) {
      setState(() {
        _courses = _courses.map((course) {
          return course.copyWith(isFavorite: false);
        }).toList();

        _favoritesOnly = false;
      });
      NotesDb.instance.clearFavoriteCourses();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All favourites have been cleared!')),
      );
    }
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );

    if (course == null) return;

    await NotesDb.instance.insertCourse(course);

    if (!mounted) return;

    setState(() {
      _courses.add(course);
    });
  }

  Future<void> _removeCourse(Course course) async {
    setState(() => _courses.remove(course));
    await NotesDb.instance.deleteCourse(course.code);
    if (course.reminderOn) {
      await ReminderService.cancel(course.code.hashCode);
    }
  }

  Future<void> _undoRemove(Course course, int index) async {
    setState(() => _courses.insert(index.clamp(0, _courses.length), course));
    await NotesDb.instance.insertCourse(course);
    if (course.reminderOn) await _scheduleBell(course);
  }

  Future<void> _saveEdit(Course old, Course edited) async {
    final index = _courses.indexOf(old);
    if (index == -1) return;

    if (_courses.any((c) => c != old && c.code == edited.code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${edited.code} already exists')),
      );
      return;
    }

    setState(() => _courses[index] = edited);
    await NotesDb.instance.updateCourse(edited, oldCode: old.code);

    if (old.reminderOn) {
      await ReminderService.cancel(old.code.hashCode);
      await _scheduleBell(edited);
    }
  }

  Future<void> _toggleBell(Course course) async {
    if (course.reminderOn) {
      await ReminderService.cancel(course.code.hashCode);
    } else if (!await _scheduleBell(course)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot read the time "${course.time}"')),
      );
      return;
    }

    if (!mounted) return;

    final index = _courses.indexWhere((c) => c.code == course.code);
    if (index == -1) return;

    setState(() {
      _courses[index] = _courses[index].copyWith(
        reminderOn: !course.reminderOn,
      );
    });
    await NotesDb.instance.updateCourse(_courses[index]);
  }

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    var courses = await NotesDb.instance.listCourses();

    if (courses.isEmpty) {
      await NotesDb.instance.seedCourses(sampleCourses);
      courses = List.of(sampleCourses);
    }

    if (!mounted) return;

    setState(() {
      _courses = courses;
      _loading = false;
    });

    for (final course in courses.where((c) => c.reminderOn)) {
      await _scheduleBell(course);
    }
  }

  Future<bool> _scheduleBell(Course course) async {
    final start = _nextOccurrence(course.day, course.time);
    if (start == null) return false;

    var when = start.subtract(const Duration(minutes: 15));

    if (!when.isAfter(DateTime.now())) {
      when = when.add(const Duration(days: 7));
    }

    await ReminderService.schedule(
      course.code.hashCode, 
      course.code,
      '${course.name} starts in 15 minutes',
      when,
    );
    return true;
  }

  DateTime? _nextOccurrence(String day, String time) {
    const weekdays = {
      'Monday': DateTime.monday,
      'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday,
      'Thursday': DateTime.thursday,
      'Friday': DateTime.friday,
      'Saturday': DateTime.saturday,
      'Sunday': DateTime.sunday,
    };

    final targetDay = weekdays[day];

    if (targetDay == null) {
      throw ArgumentError('Invalid weekday: $day');
    }

    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(time);
    if (match == null) return null;

    final hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    if (hour > 23 || minute > 59) return null;

    final now = DateTime.now();

    int daysUntil = (targetDay - now.weekday) % 7;

    var occurrence = DateTime(
      now.year,
      now.month,
      now.day + daysUntil,
      hour,
      minute,
    );

    if (!occurrence.isAfter(now)) {
      occurrence = occurrence.add(const Duration(days: 7));
    }

    return occurrence;
  }

  // Test examples:
  // Monday 09:00, asked Monday 08:00 -> today 09:00.
  // Monday 09:00, asked Monday 10:00 -> next Monday 09:00.
  // Wednesday 14:30, asked Monday 08:00 -> Wednesday 14:30.

  @override
  Widget build(BuildContext context) {
    int totalCh = 0;

    for (final course in _courses) {
      totalCh += course.creditHours;
    }

    final shown = _courses.where((course) {
      if (_favoritesOnly && !course.isFavorite) {
        return false;
      }

      return true;
    }).toList();

    shown.sort((a, b) => dayOrder[a.day]!.compareTo(dayOrder[b.day]!));

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Clear All Favourites',
            onPressed: _clearAllFavorites,
          ),
          IconButton(icon: const Icon(Icons.add), onPressed: _addCourse),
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
              child: Text('${_courses.length} courses · $totalCh credit hours'),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('★ favourites only'),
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

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _courses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.menu_book,
                          size: 56,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No courses — add one below',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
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
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: Text(
                                  course.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  )
                : shown.isEmpty
                ? const Center(child: Text('No favourite courses!'))
                : ReorderableListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: shown.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final moved = _courses.removeAt(oldIndex);
                        _courses.insert(newIndex, moved);
                      });
                    },
                    itemBuilder: (context, index) {
                      final course = shown[index];
                      final actualIndex = _courses.indexOf(course);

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
                          final removed = course;

                          _removeCourse(removed);

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${removed.code} removed'),
                              action: SnackBarAction(
                                label: 'UNDO',
                                onPressed: () =>
                                    _undoRemove(removed, actualIndex),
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
                            '${course.name} · ${course.creditHours} CH\n'
                            '${course.day} ${course.time.split('–')[0]} · ${course.venue}\n'
                            '${course.instructor ?? 'TBA'}',
                          ),
                          onTap: () async {
                            final result = await Navigator.push<Object?>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    CourseDetailScreen(course: course),
                              ),
                            );

                            if (!mounted) return;

                            if (result is Course) {
                              await _saveEdit(course, result);
                            } else if (result == true) {
                              await _removeCourse(course);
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
                                      _toggleFavorite(actualIndex);
                                      Navigator.pop(context);
                                    },
                                  ),
                                  ListTile(
                                    leading: Icon(
                                      course.enrolled
                                          ? Icons.cancel_outlined
                                          : Icons.check_circle,
                                    ),
                                    title: Text(
                                      course.enrolled
                                          ? 'Unenrol'
                                          : 'Mark as enrolled',
                                    ),
                                    onTap: () {
                                      _toggleEnrolled(actualIndex);
                                      Navigator.pop(context);
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.delete),
                                    title: const Text('Remove'),
                                    onTap: () {
                                      _removeCourse(course);
                                      Navigator.pop(context);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                  color: course.reminderOn
                                      ? Colors.blue
                                      : Colors.grey,
                                ),
                                tooltip: course.reminderOn
                                    ? 'Reminder on'
                                    : 'Reminder off',
                                onPressed: () => _toggleBell(course),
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
                                onPressed: () {
                                  _toggleFavorite(actualIndex);
                                },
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
