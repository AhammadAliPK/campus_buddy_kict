// Muhammad Naqib bin Rosli · 2310795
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

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses); // our own copy, safe to change
  }

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] =
          _courses[index].copyWith(isFavorite: !_courses[index].isFavorite);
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
      builder: (_) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(),
      ),
    );
    if (course == null) return;
    setState(() => _courses.add(course));
  }

  Future<void> _openDetail(int index) async {
    final course = _courses[index]; // capture BEFORE await
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: course),
      ),
    );
    if (result == true) {
      setState(() => _courses.remove(course));
    } else if (result is Course) {
      setState(() {
        final i = _courses.indexOf(course);
        if (i != -1) _courses[i] = result;
      });
    }
  }

  Future<void> _clearFavorites() async {
    final yes = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const ConfirmScreen(message: 'Clear all favourites?'),
      ),
    );
    if (yes != true) return;
    setState(() {
      _courses = _courses.map((c) => c.copyWith(isFavorite: false)).toList();
    });
  }

  // Week 9: ask first if the course is enrolled
  Future<bool> _confirmRemove(Course course) async {
    if (!course.enrolled) return true;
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
        false;
  }

  // Week 9: remove + UNDO
  void _removeWithUndo(int index) {
    final removed = _courses.removeAt(index);
    setState(() {});
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${removed.code} removed'),
      action: SnackBarAction(
        label: 'UNDO',
        onPressed: () => setState(() {
          final at = index > _courses.length ? _courses.length : index;
          _courses.insert(at, removed);
        }),
      ),
    ));
  }

  // Week 9: long-press menu
  void _showRowMenu(int index) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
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
        ]),
      ),
    );
  }

  // Week 10 exercise: weekday-correct next class
  static const _weekdays = {
    'Monday': DateTime.monday,
    'Tuesday': DateTime.tuesday,
    'Wednesday': DateTime.wednesday,
    'Thursday': DateTime.thursday,
    'Friday': DateTime.friday,
    'Saturday': DateTime.saturday,
    'Sunday': DateTime.sunday,
  };

  // Examples (now = Monday 08:00):
  //   Monday 09:00  -> today 09:00            (still ahead today)
  //   Monday 07:00  -> next Monday 07:00      (already passed today)
  //   Wednesday 10:00 -> this Wednesday 10:00 (2 days ahead)
  DateTime _nextOccurrence(String day, String time) {
    final parts = time.split(':');
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final now = DateTime.now();
    final target = _weekdays[day] ?? now.weekday;
    final daysAhead = (target - now.weekday) % 7; // 0..6
    var when = DateTime(now.year, now.month, now.day + daysAhead, h, m);
    if (!when.isAfter(now)) {
      // same day but the time already passed -> next week
      when = DateTime(now.year, now.month, now.day + daysAhead + 7, h, m);
    }
    return when;
  }

  // Week 10 Step 15: bell = schedule / cancel
  Future<void> _toggleReminder(int index) async {
    final course = _courses[index];
    if (!course.reminderOn && course.time.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${course.code} has no class time set')));
      return;
    }
    if (course.reminderOn) {
      await ReminderService.cancel(course.code.hashCode);
    } else {
      final when = _nextOccurrence(course.day, course.time)
          .subtract(const Duration(minutes: 15));
      await ReminderService.schedule(
        course.code.hashCode, // stable id per course
        course.code,
        '${course.name} starts in 15 minutes',
        when,
      );
    }
    if (!mounted) return;
    setState(() {
      final i = _courses.indexOf(course);
      if (i != -1) {
        _courses[i] = course.copyWith(reminderOn: !course.reminderOn);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    int totalCh = 0;
    for (final c in _courses) {
      totalCh = totalCh + c.creditHours;
    }

    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add course',
            onPressed: _addCourse,
          ),
          IconButton(
            icon: const Icon(Icons.star_border),
            tooltip: 'Clear all favourites',
            onPressed: _clearFavorites,
          ),
          IconButton(
            icon: _isGrid ? const Icon(Icons.list) : const Icon(Icons.grid_on),
            tooltip: _isGrid ? 'List view' : 'Grid view',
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
                '${_courses.length} courses · $totalCh credit hours\n'
                'Enrolled: $enrolledCh CH',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          Expanded(
            child: _isGrid
                // Swipe-to-remove is list view only: Dismissible doesn't work well in a grid
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                    ),
                    itemCount: _courses.length,
                    itemBuilder: (context, index) {
                      final course = _courses[index];
                      return Card(
                        child: InkWell(
                          onTap: () => _openDetail(index),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(course.icon, size: 40),
                                const SizedBox(height: 8),
                                Text(course.code,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                Text(course.name,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  )
                // Week 9 exercise: reorderable timetable
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _courses.length,
                    onReorder: (oldIndex, newIndex) {
                      setState(() {
                        final moved = _courses.removeAt(oldIndex);
                        if (newIndex > oldIndex) newIndex--;
                        _courses.insert(newIndex, moved);
                      });
                    },
                    itemBuilder: (context, index) {
                      final course = _courses[index];
                      return Dismissible(
                        key: ValueKey(course.code),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red.shade400,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child:
                              const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (_) => _confirmRemove(course),
                        onDismissed: (_) => _removeWithUndo(index),
                        child: ListTile(
                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,
                          leading: GestureDetector(
                            onTap: () => _toggleEnrolled(index),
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
                          subtitle: Text(course.time.isEmpty
                              ? '${course.name} · ${course.day}'
                              : '${course.name} · ${course.day} ${course.time}'),
                          // Week 10: bell + star side by side
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(course.reminderOn
                                    ? Icons.notifications_active
                                    : Icons.notifications_none),
                                tooltip: 'Remind me 15 min before',
                                onPressed: () => _toggleReminder(index),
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
                          onTap: () => _openDetail(index),
                          onLongPress: () => _showRowMenu(index),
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