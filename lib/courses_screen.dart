import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/course_detail_screen.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

const _weekdays = {
  'Monday': DateTime.monday,
  'Tuesday': DateTime.tuesday,
  'Wednesday': DateTime.wednesday,
  'Thursday': DateTime.thursday,
  'Friday': DateTime.friday,
  'Saturday': DateTime.saturday,
  'Sunday': DateTime.sunday,
};

// Monday 09:00, asked Monday 08:00 -> today 09:00
// Monday 09:00, asked Monday 10:00 -> next Monday 09:00 (7 days later)
// Friday 10:00, asked Wednesday 15:00 -> this Friday 10:00 (2 days later)
DateTime nextOccurrence(String day, String time, DateTime now) {
  final parts = time.split('-').first.trim().split(':');
  final target = _weekdays[day] ?? now.weekday;
  final daysAhead = (target - now.weekday + 7) % 7;
  var when = DateTime(
    now.year,
    now.month,
    now.day + daysAhead,
    int.parse(parts[0]),
    int.parse(parts[1]),
  );
  if (!when.isAfter(now)) {
    when = DateTime(
      when.year,
      when.month,
      when.day + 7,
      when.hour,
      when.minute,
    );
  }
  return when;
}

int reminderId(String code) {
  var id = 0;
  for (final unit in code.codeUnits) {
    id = (id * 31 + unit) & 0x7fffffff;
  }
  return id;
}

Future<void> scheduleCourseReminder(Course course) async {
  final start = nextOccurrence(course.day, course.time, DateTime.now());
  await ReminderService.schedule(
    reminderId(course.code),
    course.code,
    '${course.name} starts in 15 minutes · ${course.venue}',
    start.subtract(const Duration(minutes: 15)),
  );
}

Future<void> restoreCourseReminders() async {
  try {
    final courses = await NotesDb.instance.loadCourses(sampleCourses);
    for (final course in courses.where((c) => c.reminderOn)) {
      try {
        await scheduleCourseReminder(course);
      } catch (e) {
        debugPrint('Reminder for ${course.code} not restored: $e');
      }
    }
  } catch (e) {
    debugPrint('Reminders not restored: $e');
  }
}

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  String? _dayFilter;
  bool _favouritesOnly = false;
  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

  List<Course> _courses = List.of(sampleCourses);

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    try {
      final courses = await NotesDb.instance.loadCourses(sampleCourses);
      if (mounted) setState(() => _courses = courses);
    } catch (e) {
      debugPrint('Courses not loaded, using sample list: $e');
    }
  }

  void _save(Future<void> Function() write) =>
      write().catchError((Object e) => debugPrint('Course not saved: $e'));

  void _replace(Course old, Course updated) {
    final i = _courses.indexOf(old);
    if (i < 0) return;
    setState(() => _courses[i] = updated);
    _save(() => NotesDb.instance.saveCourse(updated));
  }

  void _remove(Course course) {
    setState(() => _courses.remove(course));
    if (course.reminderOn) {
      ReminderService.cancel(reminderId(course.code))
          .catchError((Object e) => debugPrint('Cancel failed: $e'));
    }
    _save(() => NotesDb.instance.deleteCourse(course.code));
  }

  void _toggleFavorite(Course course) =>
      _replace(course, course.copyWith(isFavorite: !course.isFavorite));

  void _toggleEnrolled(Course course) =>
      _replace(course, course.copyWith(enrolled: !course.enrolled));

  Future<void> _toggleReminder(Course course) async {
    if (course.reminderOn) {
      await ReminderService.cancel(reminderId(course.code));
    } else {
      final messenger = ScaffoldMessenger.of(context);
      void say(String text) => messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
      try {
        nextOccurrence(course.day, course.time, DateTime.now());
      } on FormatException {
        say('${course.code} has no class time yet');
        return;
      } on RangeError {
        say('${course.code} has no class time yet');
        return;
      }
      if (!await ReminderService.notificationsEnabled()) {
        say(ReminderService.permissionHelp);
        return;
      }
      await scheduleCourseReminder(course);
    }
    if (!mounted) return;
    _replace(course, course.copyWith(reminderOn: !course.reminderOn));
  }

  Future<void> _confirmRemove(Course course) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove course?'),
        content: Text('Are you sure you want to remove ${course.code}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (remove == true) _remove(course);
  }

  void _removeWithUndo(Course course) {
    final index = _courses.indexOf(course);
    _remove(course);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${course.code} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            setState(
              () => _courses.insert(index.clamp(0, _courses.length), course),
            );
            _save(() => NotesDb.instance.saveCourse(course));
            if (course.reminderOn) {
              scheduleCourseReminder(
                course,
              ).catchError((Object e) => debugPrint('Reschedule failed: $e'));
            }
          },
        ),
      ),
    );
  }

  void _showRowMenu(Course course) => showModalBottomSheet(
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
              _confirmRemove(course);
            },
          ),
        ],
      ),
    ),
  );

  Future<void> _openDetail(Course course) async {
    final removed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => CourseDetailScreen(course: course),
      ),
    );
    if (removed == true) _remove(course);
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => const AddCourseDialog(),
    );
    if (course == null || !mounted) return;
    if (_courses.any((c) => c.code == course.code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${course.code} is already in your list')),
      );
      return;
    }
    setState(() => _courses.add(course));
    _save(() => NotesDb.instance.saveCourse(course));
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
    final shown = _courses
        .where((c) => _dayFilter == null || c.day == _dayFilter)
        .where((c) => !_favouritesOnly || c.isFavorite)
        .toList();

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
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('★ Favourites only'),
                  selected: _favouritesOnly,
                  onSelected: (v) => setState(() => _favouritesOnly = v),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('All'),
                  selected: _dayFilter == null,
                  onSelected: (_) => setState(() => _dayFilter = null),
                ),
                for (final d in _days) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(d.substring(0, 3)),
                    selected: _dayFilter == d,
                    onSelected: (_) => setState(() => _dayFilter = d),
                  ),
                ],
              ],
            ),
          ),
          if (shown.isEmpty)
            const Expanded(
              child: Center(child: Text('No classes! Alhamdulillah :)')),
            )
          else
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
                      itemCount: shown.length,
                      itemBuilder: (context, index) {
                        final course = shown[index];
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _openDetail(course),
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
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: shown.length,
                      itemBuilder: (context, index) {
                        final course = shown[index];
                        // swipe-remove is list view only; Dismissible doesn't suit the grid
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
                            if (!course.enrolled) return true;
                            return await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text(
                                      'Remove enrolled course?',
                                    ),
                                    content: Text(
                                      '${course.code} is enrolled -- remove anyway?',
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
                          onDismissed: (_) => _removeWithUndo(course),
                          child: ListTile(
                            tileColor: index.isOdd
                                ? Colors.black.withValues(alpha: 0.03)
                                : null,
                            leading: GestureDetector(
                              onTap: () => _toggleEnrolled(course),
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
                            subtitle: Text(
                              '${course.name} · ${course.creditHours} CH\n'
                              '${course.day.substring(0, 3)} ${course.time} · '
                              '${course.venue} · ${course.instructor ?? 'TBA'}',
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
                            onTap: () => _openDetail(course),
                            onLongPress: () => _showRowMenu(course),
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
