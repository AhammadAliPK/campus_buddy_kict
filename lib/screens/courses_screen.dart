import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favorites_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:flutter/foundation.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;

  List<Course> _courses = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

// Week 11 Homework 1: Load saved courses
  Future<void> _loadCourses() async {
    await NotesDb.instance.seedCourses(sampleCourses);

    final courses = await NotesDb.instance.loadCourses();

    if (!mounted) return;

    setState(() {
      _courses = courses;
      _loading = false;
    });

    await _restoreReminders();
  }

  Future<void> _restoreReminders() async {
    final allowed = await ReminderService.hasPermission();

    if (!allowed || !mounted) return;

    for (final course in List.of(_courses)) {
      if (course.reminderOn && course.time.isNotEmpty) {
        var when = _nextOccurrence(course.day, course.time)
            .subtract(const Duration(minutes: 15));

        if (!when.isAfter(DateTime.now())) {
          when = when.add(const Duration(days: 7));
        }

        await ReminderService.schedule(
          _reminderId(course.code),
          course.code,
          '${course.name} starts in 15 minutes',
          when,
        );
      }
    }
  }

  Future<void> _toggleFavorite(Course course) async {
    final index = _courses.indexWhere((c) => c.code == course.code);
    if (index == -1) return;
    final updated = _courses[index].copyWith(isFavorite: !_courses[index].isFavorite);
    await NotesDb.instance.updateCourse(updated);
    if (!mounted) return;
    final i = _courses.indexWhere((c) => c.code == course.code);
    if (i != -1) setState(() => _courses[i] = updated);
  }

  Future<void> _clearAllFavorites() async {
    final confirmed = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => const ClearFavoritesScreen()));
    if (!mounted || confirmed != true) return;
    final updated = _courses.map((c) => c.copyWith(isFavorite: false)).toList();
    for (final course in updated) {
      await NotesDb.instance.updateCourse(course);
    }
    if (mounted) setState(() => _courses = updated);
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(context: context,
        builder: (_) => const AddCourseDialog());
    if (!mounted || course == null) return;
    if (_courses.any((c) => c.code == course.code)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Course already exists')));
      return;
    }
    await NotesDb.instance.insertCourse(course);
    if (mounted) setState(() => _courses.add(course));
  }

  Future<void> _removeCourse(Course course) async {
    await NotesDb.instance.deleteCourse(course.code);
    if (course.reminderOn) await ReminderService.cancel(_reminderId(course.code));
    if (mounted) setState(() => _courses.removeWhere((c) => c.code == course.code));
  }

  Future<void> _openCourseDetail(Course course) async {
    final removed = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)));
    if (!mounted || removed != true) return;
    await _removeCourse(course);
  }

  // Stable notification ID across app restarts; separate from Fajr ID 1001.
  int _reminderId(String code) {
    var hash = 0;
    for (final unit in code.codeUnits) {
      hash = (hash * 31 + unit) & 0x3fffffff;
    }
    return hash + 2000;
  }

  // Homework 2: Check permission before enabling a reminder.
  Future<void> _toggleReminder(Course course) async {
    if (course.reminderOn) {
      await ReminderService.cancel(_reminderId(course.code));
    } else {
      final allowed = await ReminderService.hasPermission();
      if (!mounted) return;

      if (!allowed) {
        final settingsPath = defaultTargetPlatform == TargetPlatform.iOS
            ? 'Settings → Notifications → Campus Buddy KICT'
            : 'Settings → Apps → Campus Buddy KICT → Notifications';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Notifications are disabled. Enable them in $settingsPath.'),
            duration: const Duration(seconds: 5),
          ),
        );
        return;
      }

      if (course.time.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No class time available')),
        );
        return;
      }

      final when = _nextOccurrence(course.day, course.time)
          .subtract(const Duration(minutes: 15));
      if (!when.isAfter(DateTime.now())) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The reminder time has already passed')),
        );
        return;
      }

      await ReminderService.schedule(
        _reminderId(course.code),
        course.code,
        '${course.name} starts in 15 minutes',
        when,
      );
    }

    if (!mounted) return;
    final currentIndex = _courses.indexWhere((item) => item.code == course.code);
    if (currentIndex == -1) return;
    final updated = _courses[currentIndex].copyWith(reminderOn: !course.reminderOn);
    await NotesDb.instance.updateCourse(updated);
    if (!mounted) return;
    final i = _courses.indexWhere((c) => c.code == course.code);
    if (i != -1) setState(() => _courses[i] = updated);
  }

  // Test 1: Monday 09:00, asked Monday 08:00 -> today 09:00
  // Test 2: Monday 09:00, asked Monday 10:00 -> next Monday 09:00
  // Test 3: Thursday 14:00, asked Tuesday 08:00 -> Thursday 14:00
  DateTime _nextOccurrence(String day, String time) {
    final weekdays = {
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
    final targetDay = weekdays[day]!;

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

  @override
  Widget build(BuildContext context) {
    int totalCh = 0;

    for (final course in _courses) {
      totalCh += course.creditHours;
    }

    final enrolledCh = _courses
        .where((course) => course.enrolled)
        .fold<int>(
      0,
          (sum, course) => sum + course.creditHours,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.star_outline),
            tooltip: 'Clear all favourites',
            onPressed: _loading ? null : _clearAllFavorites,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add course',
            onPressed: _loading ? null : _addCourse,
          ),
          IconButton(
            icon: Icon(
              _isGrid ? Icons.grid_on : Icons.list,
            ),
            tooltip: _isGrid ? 'List view' : 'Grid view',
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
                '${_courses.length} courses · '
                    '$totalCh credit hours\n'
                    'Enrolled: $enrolledCh CH',
              ),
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
              itemCount: _courses.length,
              itemBuilder: (context, index) {
                final course = _courses[index];

                return Card(
                  child: InkWell(
                    onTap: () =>
                        _openCourseDetail(course),
                    child: Center(
                      child: Column(
                        mainAxisAlignment:
                        MainAxisAlignment.center,
                        children: [
                          Icon(
                            course.icon,
                            size: 40,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            course.code,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Padding(
                            padding:
                            const EdgeInsets.symmetric(
                              horizontal: 8,
                            ),
                            child: Text(
                              course.name,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow:
                              TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            )
                : ListView.builder(
              padding:
              const EdgeInsets.symmetric(vertical: 8),
              itemCount: _courses.length,
              itemBuilder: (context, index) {
                final course = _courses[index];

                // Swipe-remove is supported in list view only.
                return Dismissible(
                  key: ValueKey(course.code),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red.shade400,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(
                      right: 24,
                    ),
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

                  onDismissed: (_) async {
                    setState(() => _courses.removeWhere((c) => c.code == course.code));
                    await NotesDb.instance.deleteCourse(course.code);
                    if (course.reminderOn) {
                      await ReminderService.cancel(_reminderId(course.code));
                    }
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${course.code} removed'),
                        action: SnackBarAction(
                          label: 'UNDO',
                          onPressed: () async {
                            if (_courses.any((c) => c.code == course.code)) return;
                            await NotesDb.instance.insertCourse(course);
                            if (!mounted) return;
                            setState(() => _courses.insert(
                                index > _courses.length ? _courses.length : index, course));
                            if (course.reminderOn) await _restoreReminders();
                          },
                        ),
                      ),
                    );
                  },

                  child: ListTile(
                    tileColor: index.isOdd
                        ? Colors.black.withValues(
                      alpha: 0.03,
                    )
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
                      '${course.name} · '
                          '${course.creditHours} CH · '
                          '${course.day}',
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
                          onPressed: () => _toggleReminder(course),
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
                          onPressed: () => _toggleFavorite(course),
                        ),
                      ],
                    ),
                    onTap: () =>
                        _openCourseDetail(course),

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
                                _toggleFavorite(course);
                                Navigator.pop(context);
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.delete),
                              title: const Text('Remove'),
                              onTap: () {
                                Navigator.pop(context);
                                _removeCourse(course);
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
