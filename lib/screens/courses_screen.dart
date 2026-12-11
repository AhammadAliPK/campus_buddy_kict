import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';   // <- ADD

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {

  bool _isGrid = false;
  late List<Course> _courses;
  bool _favouritesOnly = false;

  static const _dayOrder = {
    'Monday': 1,
    'Tuesday': 2,
    'Wednesday': 3,
    'Thursday': 4,
    'Friday': 5,
  };

  void _sortByDay() {
    _courses.sort((a, b) => _dayOrder[a.day]!.compareTo(_dayOrder[b.day]!));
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

  Future<void> _clearFavourites() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ConfirmScreen(),
      ),
    );
    if (ok == true) {
      setState(() {
        for (int i = 0; i < _courses.length; i++) {
          _courses[i] = _courses[i].copyWith(isFavorite: false);
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses);
    _sortByDay();
  }

  // Week 10 exercise: weekday-correct next occurrence of a class.
  // Examples (all checked):
  //   Monday 09:00, asked Monday 08:00    -> today 09:00
  //   Monday 09:00, asked Monday 10:00    -> next Monday 09:00 (already passed today)
  //   Monday 14:00, asked Wednesday 10:00 -> next Monday 14:00 (5 days later)
  DateTime _nextOccurrence(String day, String time) {
    const weekdays = {
      'Monday': DateTime.monday, 'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday, 'Thursday': DateTime.thursday,
      'Friday': DateTime.friday, 'Saturday': DateTime.saturday,
      'Sunday': DateTime.sunday,
    };
    final parts = time.split(':');
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final now = DateTime.now();
    final target = weekdays[day] ?? now.weekday; // unknown day name -> today
    final daysAhead = (target - now.weekday) % 7; // 0 = today, 1..6 later this week
    var when = DateTime(now.year, now.month, now.day + daysAhead, h, m);
    // the right day, but that time already passed -> same day next week
    if (!when.isAfter(now)) {
      when = DateTime(now.year, now.month, now.day + daysAhead + 7, h, m);
    }
    return when;
  }

  @override
  Widget build(BuildContext context) {
    int totalCh = 0; // ← NEW
    for (final c in _courses) {
      totalCh = totalCh + c.creditHours;
    }
    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    final shown = _courses
        .where((c) => c.day == 'Monday')
        .where((c) => !_favouritesOnly || c.isFavorite)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _addCourse,
          ),
          IconButton(
            icon: const Icon(Icons.star_outline),
            tooltip: 'Clear all favourites',
            onPressed: _clearFavourites,
          ),
          IconButton(
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list),
            tooltip: 'Grid view',
            onPressed: () => setState(() => _isGrid = !_isGrid), // D. wires this up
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
                'Enrolled: $enrolledCh CH'),
            ),
          ),
          Row(
            children: [
              FilterChip(
                label: const Text('★ favourites only'),
                selected: _favouritesOnly,
                onSelected: (v) => setState(() => _favouritesOnly = v),
              ),
            ],
          ),
          Expanded(
            // Week 9 homework 2: empty state when every course is removed
            child: _courses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No courses — add one below'),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _addCourse, // the Week 5 add popup
                          icon: const Icon(Icons.add),
                          label: const Text('Add a course'),
                        ),
                      ],
                    ),
                  )
                : _isGrid // ← CHANGED
                // Swipe-remove is in the list view only — Dismissible doesn't really work in the grid.
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2, // two cards per row
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                    ),
                    itemCount: _courses.length,
                    itemBuilder: (context, index) {
                      final course = _courses[index];
                      return Card(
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
                      );
                    },
                  )
                : shown.isEmpty
                ? const Center(child: Text('No classes! Alhamdulillah :)'))
                // Week 9 exercise: ListView.builder -> ReorderableListView.builder.
                // Answer: yes, drag-to-reorder conflicts with the long-press bottom
                // sheet, because both listen for the same long-press gesture, so the
                // drag starts and the menu no longer opens on a phone. Swipe-remove
                // doesn't fight it: swiping is a horizontal drag, reordering needs a
                // long-press first.
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shown.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        // The list shows a filtered view (shown), so reorder that
                        // view, then write it back into the same slots of _courses.
                        final slots = [for (final c in shown) _courses.indexOf(c)];
                        final moved = shown.removeAt(oldIndex);
                        shown.insert(newIndex, moved);
                        for (var i = 0; i < slots.length; i++) {
                          _courses[slots[i]] = shown[i];
                        }
                      });
                    },
                    itemBuilder: (context, index) {
                      final course = shown[index];
                      return Dismissible( // Week 9 Step 2
                        key: ValueKey(course.code),
                        direction: DismissDirection.endToStart, // swipe right -> left only
                        background: Container(
                          color: Colors.red.shade400, // revealed behind the row
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (_) async { // Week 9 Step 3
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
                        onDismissed: (_) { // Week 9 Step 4
                          final at = _courses.indexOf(course); // position in the full list
                          final removed = _courses.removeAt(at); // remember WHAT you removed
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text('${removed.code} removed'),
                            action: SnackBarAction(
                              label: 'UNDO',
                              onPressed: () => setState(() => _courses.insert(at, removed)),
                            ),
                          ));
                        },
                        child: ListTile(
                        tileColor: index.isOdd
                        ? Colors.black.withValues(alpha: 0.03)
                        : null,
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                          child: Icon(
                            course.enrolled
                                ? Icons.check_circle
                                : course.icon,
                            color: course.enrolled
                                ? Colors.green
                                : Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                        ),
                        title: Text(course.code),
                        subtitle: Text(
                          '${course.name} · ${course.day}\n'
                          '${course.day.substring(0, 3)} ${course.time} · ${course.venue} · ${course.instructor ?? 'TBA'}',
                        ),
                        isThreeLine: true,
                        trailing: Row(                                     // <- UPDATE
                          mainAxisSize: MainAxisSize.min,                  // <- ADD
                          children: [                                      // <- ADD
                            IconButton(                                    // <- ADD
                              icon: Icon(course.reminderOn
                                  ? Icons.notifications_active
                                  : Icons.notifications_none),
                              onPressed: () async {                        // <- UPDATE
                                // Courses without an 'HH:MM' time (e.g. 'TBA' or
                                // '08:00-09:20') can't be scheduled — say so.
                                if (!RegExp(r'^\d{1,2}:\d{2}$').hasMatch(course.time)) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                      content: Text('${course.code} has no class time to remind you about')));
                                  return;
                                }
                                // Assignment 8 (2): never fail silently when
                                // notifications are switched off for the app
                                if (!course.reminderOn &&
                                    !await ReminderService.notificationsAllowed()) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                      content: Text('Notifications are off. Turn them on: '
                                          '${ReminderService.settingsPath}')));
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
                                final index = _courses.indexOf(course);
                                setState(() => _courses[index] =
                                    _courses[index].copyWith(reminderOn: !course.reminderOn));
                              },                                           // <- UPDATE
                            ),                                             // <- ADD
                            IconButton(
                              icon: Icon(
                                course.isFavorite
                                  ? Icons.star
                                  : Icons.star_border,
                                color: course.isFavorite ? Colors.amber : null,
                              ),
                            onPressed: () => _toggleFavorite(_courses.indexOf(course)),
                            ),
                          ],                                               // <- UPDATE
                        ),
                        onTap: () async {
                          final result = await Navigator.push<Object>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CourseDetailScreen(course: course),
                            ),
                          );
                          if (result == null) return; // back = cancelled
                          if (result == true) {
                            setState(() => _courses.removeAt(_courses.indexOf(course)));
                          } else if (result is Course) {
                            setState(() => _courses[_courses.indexOf(course)] = result);
                          }
                        },
                        onLongPress: () => showModalBottomSheet( // Week 9 Step 6
                          context: context,
                          builder: (context) => SafeArea(
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              ListTile(
                                leading: const Icon(Icons.star),
                                title: const Text('Toggle favourite'),
                                onTap: () {
                                  _toggleFavorite(_courses.indexOf(course));
                                  Navigator.pop(context); // close the menu
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.delete),
                                title: const Text('Remove'),
                                onTap: () {
                                  _courses.removeAt(_courses.indexOf(course));
                                  setState(() {});
                                  Navigator.pop(context); // close the menu
                                },
                              ),
                            ]),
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
