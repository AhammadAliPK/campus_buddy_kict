import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  bool _favouritesOnly = false;
  late List<Course> _courses;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses);
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    try {
      var stored = await NotesDb.instance.listCourses();
      if (stored.isEmpty) {
        stored = List.of(sampleCourses);
        await NotesDb.instance.replaceCourses(stored);
      }
      if (!mounted) return;
      setState(() => _courses = stored);
    } catch (e) {
      debugPrint('CoursesScreen load failed: $e');
    }
  }

  Future<void> _persistCourses() async {
    try {
      await NotesDb.instance.replaceCourses(List<Course>.of(_courses));
    } catch (e) {
      debugPrint('CoursesScreen save failed: $e');
    }
  }

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
    _persistCourses();
  }

  // Monday 09:00, asked Monday 08:00 -> today 09:00
  // Monday 09:00, asked Monday 10:00 -> next Monday 09:00
  // Monday 09:00, asked Tuesday 10:00 -> next Monday 09:00
  DateTime _nextOccurrence(String day, String time) =>
      ReminderService.nextOccurrence(day, time);

  Future<void> _toggleReminder(int index) async {
    final course = _courses[index];
    final enabled = await ReminderService.checkNotificationsEnabled();
    if (!mounted) return;
    if (!enabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are off. Enable them in Settings → Apps → '
            'Campus Buddy KICT → Notifications (iPhone: Settings → '
            'Notifications → Campus Buddy KICT).',
          ),
        ),
      );
      return;
    }
    if (course.time.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${course.code} has no class time yet')),
      );
      return;
    }
    if (course.reminderOn) {
      await ReminderService.cancel(course.code.hashCode);
    } else {
      final when = _nextOccurrence(
        course.day,
        course.time,
      ).subtract(const Duration(minutes: 15));
      if (!when.isAfter(DateTime.now())) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${course.code} starts in under 15 minutes — no reminder set',
            ),
          ),
        );
        return;
      }
      await ReminderService.schedule(
        course.code.hashCode,
        course.code,
        '${course.name} starts in 15 minutes',
        when,
      );
    }
    if (!mounted) return;
    setState(() => _courses[index] = _courses[index].copyWith(
      reminderOn: !course.reminderOn,
    ));
    _persistCourses();
  }

  Future<bool> _confirmDismiss(Course course) async {
    if (!course.enrolled) {
      return true;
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
        false;
  }

  void _removeWithUndo(int index) {
    final removed = _courses.removeAt(index);
    setState(() {});
    _persistCourses();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${removed.code} removed'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () {
              setState(() {
                final at = index > _courses.length ? _courses.length : index;
                _courses.insert(at, removed);
              });
              _persistCourses();
            },
          ),
        ),
      );
  }

  void _showCourseMenu(int index) {
    showModalBottomSheet(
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
                _persistCourses();
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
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
    _persistCourses();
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
    final visible = _favouritesOnly
        ? _courses.where((c) => c.isFavorite).toList()
        : _courses;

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
            icon: Icon(_isGrid ? Icons.list : Icons.grid_on),
            tooltip: _isGrid ? 'List view' : 'Grid view',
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
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('★ favourites only'),
                selected: _favouritesOnly,
                onSelected: (v) => setState(() => _favouritesOnly = v),
              ),
            ),
          ),
          Expanded(
            child: visible.isEmpty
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
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final course = visible[index];
                      return Card(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                course.enrolled
                                    ? Icons.check_circle
                                    : course.icon,
                                size: 40,
                                color: course.enrolled ? Colors.green : null,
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
                      );
                    },
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final course = visible[index];
                      final realIndex = _courses.indexOf(course);
                      // Swipe-to-remove is only used in the list view —
                      // Dismissible does not work well in the grid view.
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
                        confirmDismiss: (_) => _confirmDismiss(course),
                        onDismissed: (_) => _removeWithUndo(realIndex),
                        child: ListTile(
                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.primaryContainer,
                            child: Icon(
                              course.enrolled
                                  ? Icons.check_circle
                                  : course.icon,
                              color: course.enrolled
                                  ? Colors.green
                                  : Theme.of(
                                      context,
                                    ).colorScheme.onPrimaryContainer,
                            ),
                          ),
                          title: Text(course.code),
                          subtitle: Text(
                            course.time.isEmpty
                                ? '${course.name} · ${course.day}'
                                : '${course.name} · ${course.day} ${course.time}',
                          ),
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
                                onPressed: () => _toggleReminder(realIndex),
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
                                onPressed: () => _toggleFavorite(realIndex),
                              ),
                            ],
                          ),
                          onTap: () async {
                            final removed = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CourseDetailScreen(
                                  course: course,
                                  onCourseUpdated: (updated) {
                                    if (!mounted ||
                                        realIndex < 0 ||
                                        realIndex >= _courses.length) {
                                      return;
                                    }
                                    setState(
                                      () => _courses[realIndex] = updated,
                                    );
                                    _persistCourses();
                                  },
                                ),
                              ),
                            );
                            if (removed == true && mounted) {
                              setState(() {
                                if (realIndex >= 0 &&
                                    realIndex < _courses.length) {
                                  _courses.removeAt(realIndex);
                                }
                              });
                              _persistCourses();
                            }
                          },
                          onLongPress: () => _showCourseMenu(realIndex),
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
