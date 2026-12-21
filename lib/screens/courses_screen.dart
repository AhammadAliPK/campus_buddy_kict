import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  late List<Course> _courses;

  // Assignment 3: filters
  bool _favouritesOnly = false;
  String _dayFilter = 'All';
  static const _dayOptions = [
    'All', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'
  ];

  bool _loaded = false; // true once the database has been read

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses); // shown until the database answers
    _loadCourses();
  }

  // Homework 1: load from the database; first run = seed from sampleCourses
  Future<void> _loadCourses() async {
    final saved = await NotesDb.instance.loadCourses();
    if (saved.isEmpty) {
      await NotesDb.instance.saveCourses(_courses); // first run: seed
    } else if (mounted) {
      super.setState(() => _courses = saved); // super: nothing new to save
    }
    _loaded = true;
    _restoreReminders();
  }

  // Homework 2: notifications don't survive a reinstall/reboot reliably,
  // so on every app start re-schedule each course whose bell is on.
  Future<void> _restoreReminders() async {
    await ReminderService.init();
    if (!await ReminderService.isAllowed()) return;
    for (final c in _courses.where((c) => c.reminderOn)) {
      final next = _nextOccurrence(c.day, c.time);
      if (next == null) continue;
      await ReminderService.schedule(c.code.hashCode, c.code,
          '${c.name} starts in 15 minutes',
          next.subtract(const Duration(minutes: 15)));
    }
  }

  // Homework 1: every change to the list goes through setState, so saving
  // here covers add, star, enroll, bell, remove, undo and clear-favourites.
  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    if (_loaded) NotesDb.instance.saveCourses(_courses);
  }

  // The toggles look the course up in _courses, so they stay correct
  // even when the screen shows a filtered list.
  void _toggleFavorite(Course course) {
    final i = _courses.indexOf(course);
    setState(() {
      _courses[i] = _courses[i].copyWith(isFavorite: !_courses[i].isFavorite);
    });
  }

  void _toggleEnrolled(Course course) {
    final i = _courses.indexOf(course);
    setState(() {
      _courses[i] = _courses[i].copyWith(enrolled: !_courses[i].enrolled);
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(),
      ),
    );
    if (course == null) return; // the user cancelled
    setState(() => _courses.add(course));
  }

  // Assignment 3: long-press a row -> "Are you sure?" -> remove
  Future<void> _confirmRemove(Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove course?'),
        content: Text('Are you sure you want to remove ${course.code}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return; // Cancel, or tapped outside
    setState(() => _courses.remove(course));
  }

  // Week 6 Step 5: open the detail page and wait for its answer.
  // The course is captured before await, then found again by indexOf,
  // so the right row is removed even when the list is filtered.
  Future<void> _openDetail(Course course) async {
    final removed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: course),
      ),
    );
    if (removed == true) {
      setState(() => _courses.removeAt(_courses.indexOf(course)));
    }
  }

  // Week 6 exercise: works here because this screen owns _courses.
  Future<void> _clearFavourites() async {
    final yes = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ConfirmScreen(
          message: 'Clear all favourites?',
        ),
      ),
    );
    if (yes != true) return; // No, or the back button
    setState(() {
      for (int i = 0; i < _courses.length; i++) {
        _courses[i] = _courses[i].copyWith(isFavorite: false);
      }
    });
  }

  // Steps 13 + in-class exercise: the next real class time.
  // Handles a range like '15:30–16:50' (uses the start) and two days like
  // 'Monday & Wednesday' (the earliest upcoming one wins).
  // Returns null when the time can't be read (e.g. 'TBA').
  //
  // Test examples:
  //   'Monday' 09:00, asked Monday 08:00    -> today 09:00
  //   'Monday' 09:00, asked Monday 10:00    -> next Monday 09:00 (7 days later)
  //   'Monday & Wednesday' 14:00, asked Tuesday 12:00 -> Wednesday 14:00
  DateTime? _nextOccurrence(String day, String time) {
    final start = time.split(RegExp(r'[–-]')).first.trim();
    final parts = start.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;

    const weekdays = {
      'monday': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'friday': DateTime.friday,
      'saturday': DateTime.saturday,
      'sunday': DateTime.sunday,
    };
    final now = DateTime.now();
    final days = weekdays.entries
        .where((e) => day.toLowerCase().contains(e.key))
        .map((e) => e.value)
        .toList();

    if (days.isEmpty) {
      // unknown day name: the crude Step 13 rule (today, else tomorrow)
      var when = DateTime(now.year, now.month, now.day, h, m);
      if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
      return when;
    }

    DateTime? best;
    for (final d in days) {
      final ahead = (d - now.weekday + 7) % 7; // 0 = today
      var when = DateTime(now.year, now.month, now.day + ahead, h, m);
      if (!when.isAfter(now)) {
        when = DateTime(now.year, now.month, now.day + ahead + 7, h, m);
      }
      if (best == null || when.isBefore(best)) best = when;
    }
    return best;
  }

  // Step 15: bell on = schedule 15 min before class, bell off = cancel
  Future<void> _toggleReminder(Course course) async {
    // Assignment 8 (2): permission denied -> say how to fix it
    if (!course.reminderOn && !await ReminderService.isAllowed()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ReminderService.howToEnable),
        duration: const Duration(seconds: 6),
      ));
      return;
    }
    if (course.reminderOn) {
      await ReminderService.cancel(course.code.hashCode);
    } else {
      final next = _nextOccurrence(course.day, course.time);
      if (next == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${course.code} has no class time to remind you')));
        return;
      }
      await ReminderService.schedule(
        course.code.hashCode, // stable id per course
        course.code,
        '${course.name} starts in 15 minutes',
        next.subtract(const Duration(minutes: 15)),
      );
    }
    final i = _courses.indexOf(course); // works with filters on
    if (i == -1 || !mounted) return;
    setState(() =>
        _courses[i] = _courses[i].copyWith(reminderOn: !course.reminderOn));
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

    // Assignment 3: the day filter and favourites filter both work on
    // _courses, so added, starred and removed courses are always included.
    final shown = _courses
        .where((c) => _dayFilter == 'All' || c.day.contains(_dayFilter))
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
            icon: const Icon(Icons.star_half),
            tooltip: 'Clear all favourites',
            onPressed: _clearFavourites,
          ),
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
                '${_courses.length} courses · $totalCh credit hours\n'
                'Enrolled: $enrolledCh CH',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('★ favourites only'),
                  selected: _favouritesOnly,
                  onSelected: (v) => setState(() => _favouritesOnly = v),
                ),
                const SizedBox(width: 8),
                for (final d in _dayOptions) ...[
                  ChoiceChip(
                    label: Text(d),
                    selected: _dayFilter == d,
                    onSelected: (_) => setState(() => _dayFilter = d),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Text(_favouritesOnly
                        ? 'No starred courses here yet'
                        : 'No classes! Alhamdulillah :)'))
                : _isGrid
                    // Swipe-to-remove is list view only: Dismissible doesn't work well in a grid.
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
                            child: InkWell(
                              onTap: () => _openDetail(course),
                              onLongPress: () => _confirmRemove(course),
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      course.enrolled
                                          ? Icons.check_circle
                                          : course.icon,
                                      size: 40,
                                      color:
                                          course.enrolled ? Colors.green : null,
                                    ),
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
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: shown.length,
                        itemBuilder: (context, index) {
                          final course = shown[index];
                          return Dismissible(
                            key: ValueKey(course.code),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Colors.red.shade400,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              child: const Icon(Icons.delete,
                                  color: Colors.white),
                            ),
                            confirmDismiss: (_) async {
                              if (!course.enrolled) return true;
                              return await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title:
                                          const Text('Remove enrolled course?'),
                                      content: Text(
                                          '${course.code} is enrolled — remove anyway?'),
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
                                  false; // tapped outside = Keep
                            },
                            onDismissed: (_) {
                              // shown[index] != _courses[index] when filtered,
                              // so find the course's real position first
                              final i = _courses.indexOf(course);
                              final removed = _courses.removeAt(i);
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text('${removed.code} removed'),
                                action: SnackBarAction(
                                  label: 'UNDO',
                                  onPressed: () => setState(() => _courses
                                      .insert(i.clamp(0, _courses.length), removed)),
                                ),
                              ));
                            },
                            child: ListTile(
                            tileColor: index.isOdd
                                ? Colors.black.withValues(alpha: 0.03)
                                : null,
                            // Week 6: a row tap opens the detail page,
                            // so enrolling moved to tapping this icon.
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
                                '${course.day} ${course.time} · ${course.venue}\n'
                                '${course.instructor ?? 'TBA'}'),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none),
                                  tooltip: 'Remind me 15 min before class',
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
                            onLongPress: () => showModalBottomSheet(
                              context: context,
                              builder: (sheetContext) => SafeArea(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ListTile(
                                        leading: const Icon(Icons.star),
                                        title: const Text('Toggle favourite'),
                                        onTap: () {
                                          _toggleFavorite(course);
                                          Navigator.pop(sheetContext);
                                        },
                                      ),
                                      ListTile(
                                        leading: const Icon(Icons.delete),
                                        title: const Text('Remove'),
                                        onTap: () {
                                          Navigator.pop(sheetContext);
                                          _confirmRemove(course); // keeps the Week 5 confirm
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
