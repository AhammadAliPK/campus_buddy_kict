import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/confirm_clear_screen.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/data/sample_courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _showGrid = false;

  late List<Course> _courses;

  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

  String? _selectedDay; //null means "All"

  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses); // instant first frame
    _loadCourses(); // Week 11 homework 1: replace with DB contents
  }

  // ---- Week 11 homework 1+2: SQLite persistence + reminder restore ----

  /// Load courses from the courses table; first run seeds
  /// sampleCourses (inside loadOrSeedCourses). DB unavailable
  /// (widget tests) -> keep the in-memory sample list.
  Future<void> _loadCourses() async {
    try {
      final loaded = await NotesDb.instance.loadOrSeedCourses(sampleCourses);
      if (!mounted) return;
      setState(() => _courses = loaded);
      await _restoreReminders(loaded);
    } catch (_) {
      // Keep sampleCourses already on screen.
    }
  }

  /// Homework 2: on app start, re-schedule every reminderOn course,
  /// so Week 10 bells survive a kill/restart (they live in the DB).
  Future<void> _restoreReminders(List<Course> courses) async {
    await ReminderService.init();
    for (final c in courses.where((c) => c.reminderOn)) {
      try {
        final when = _nextOccurrence(
          c.day,
          c.time,
        ).subtract(const Duration(minutes: 15));
        await ReminderService.schedule(
          c.code.hashCode,
          c.code,
          '${c.name} starts in 15 minutes',
          when,
        );
      } catch (_) {
        // Notifications plugin unavailable on this platform/test:
        // the flag stays saved in the DB for the next real launch.
      }
    }
  }

  Future<void> _persistCourse(Course c) async {
    try {
      await NotesDb.instance.upsertCourse(c);
    } catch (_) {}
  }

  Future<void> _persistDelete(String code) async {
    try {
      await NotesDb.instance.deleteCourse(code);
    } catch (_) {}
  }

  void _toggleFavorite(Course course) {
    final i = _courses.indexWhere((c) => c.code == course.code);
    if (i == -1) return;
    setState(() {
      _courses[i] = _courses[i].copyWith(isFavorite: !_courses[i].isFavorite);
    });
    _persistCourse(_courses[i]);
  }

  void _toggleEnrolled(Course course) {
    final i = _courses.indexWhere((c) => c.code == course.code);
    if (i == -1) return;
    setState(() {
      _courses[i] = _courses[i].copyWith(enrolled: !_courses[i].enrolled);
    });
    _persistCourse(_courses[i]);
  }

  int _weekdayNumber(String day) {
    switch (day.trim().toLowerCase()) {
      case 'monday':
        return DateTime.monday;
      case 'tuesday':
        return DateTime.tuesday;
      case 'wednesday':
        return DateTime.wednesday;
      case 'thursday':
        return DateTime.thursday;
      case 'friday':
        return DateTime.friday;
      case 'saturday':
        return DateTime.saturday;
      case 'sunday':
        return DateTime.sunday;
      default:
        return -1; // unknown day -> crude fallback below
    }
  }

  /// Next real occurrence of a weekly class.
  ///
  /// [time] may be 'HH:MM' or a range like '08:00 - 10:00' (start is used).
  /// Weekday-correct: today if the start time is still ahead, else the
  /// same weekday next week. Unknown day names fall back to the crude
  /// lab rule (today if ahead, else tomorrow).
  ///
  /// Test examples (as required by the in-class exercise):
  /// - "Monday 09:00, asked Monday 08:00 -> today 09:00"
  /// - "Monday 09:00, asked Monday 10:00 -> next Monday 09:00 (+7 days)"
  /// - "Friday 14:00, asked Monday 10:00 -> this Friday 14:00 (+4 days)"
  DateTime _nextOccurrence(String day, String time) {
    // Take the start of a range: '08:00 - 10:00' -> '08:00'.
    final start = time.split('-')[0].trim().split(' ')[0];
    final parts = start.split(':');
    final h = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 8 : 8;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;

    final now = DateTime.now();
    var todayAtClass = DateTime(now.year, now.month, now.day, h, m);

    final target = _weekdayNumber(day);
    if (target == -1) {
      // Crude fallback for unknown/empty day: tomorrow if passed.
      if (!todayAtClass.isAfter(now)) {
        todayAtClass = todayAtClass.add(const Duration(days: 1));
      }
      return todayAtClass;
    }

    var daysAhead = (target - now.weekday) % 7;
    if (daysAhead == 0) {
      // Same weekday: today if still ahead, else next week.
      if (todayAtClass.isAfter(now)) return todayAtClass;
      daysAhead = 7;
    }
    return todayAtClass.add(Duration(days: daysAhead));
  }

  Future<void> _toggleReminder(BuildContext context, Course course) async {
    // Turning off: cancel by the stable per-course id.
    if (course.reminderOn) {
      await ReminderService.cancel(course.code.hashCode);
      final i = _courses.indexWhere((c) => c.code == course.code);
      if (i != -1 && context.mounted) {
        setState(() => _courses[i] = _courses[i].copyWith(reminderOn: false));
        _persistCourse(_courses[i]); // homework 1: flag into courses table
      }
      return;
    }

    // Turning on: need a parseable class start time.
    final start = course.time.split('-')[0].trim().split(' ')[0];
    if (start.isEmpty || !start.contains(':')) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Add a class time first (e.g. 14:00).')),
        );
      }
      return;
    }

    // Permission-denied UX: never fail silently.
    final allowed = await ReminderService.areNotificationsEnabled();
    if (!allowed && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are off. Switch on: '
            'Settings > Apps > Campus Buddy KICT > Notifications '
            '(iPhone: Settings > Notifications > Campus Buddy KICT).',
          ),
          duration: Duration(seconds: 5),
        ),
      );
      return;
    }

    final when = _nextOccurrence(
      course.day,
      course.time,
    ).subtract(const Duration(minutes: 15));
    await ReminderService.schedule(
      course.code.hashCode, // stable id per course
      course.code,
      '${course.name} starts in 15 minutes',
      when,
    );
    final i = _courses.indexWhere((c) => c.code == course.code);
    if (i != -1 && context.mounted) {
      setState(() => _courses[i] = _courses[i].copyWith(reminderOn: true));
      _persistCourse(_courses[i]); // homework 1+2: restored on next start
    }
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );
    if (course == null) return;
    setState(() => _courses.add(course));
    _persistCourse(course); // homework 1: add writes to the DB
  }

  Future<void> _confirmRemove(Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove ${course.code}?'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() => _courses.removeWhere((c) => c.code == course.code));
      _persistDelete(course.code); // homework 1: remove writes to the DB
    }
  }

  List<Course> get _visibleCourses {
    final day = _selectedDay;

    var list = day == null
        ? List<Course>.of(_courses)
        : _courses.where((course) => course.day == day).toList();
    if (_favoritesOnly) {
      list = list.where((course) => course.isFavorite).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    var totalCh = 0;
    for (final c in _courses) {
      totalCh += c.creditHours;
    }
    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Timetable'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _addCourse),
          IconButton(
            tooltip: _showGrid ? 'Show List' : 'Show Grid',
            icon: Icon(_showGrid ? Icons.list : Icons.grid_view),
            onPressed: () {
              setState(() {
                _showGrid = !_showGrid;
              });
            },
          ),
          IconButton(
            tooltip: 'Clear favourites',
            icon: const Icon(Icons.star_outline),
            onPressed: () async {
              final yes = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const ConfirmClearScreen()),
              );
              if (yes == true) {
                setState(() {
                  _courses = [
                    for (final c in _courses) c.copyWith(isFavorite: false),
                  ];
                });
                for (final c in _courses) {
                  _persistCourse(c);
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${_courses.length} courses · $totalCh credit hours\n'
                  'Enrolled: $enrolledCh CH',
                ),
              ),
            ),
          ),
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _days.length + 1,
              itemBuilder: (context, index) {
                final day = index == 0 ? 'All' : _days[index - 1];
                final selected = day == 'All'
                    ? _selectedDay == null
                    : _selectedDay == day;

                return ChoiceChip(
                  label: Text(day),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _selectedDay = day == 'All' ? null : day;
                    });
                  },
                );
              },
              separatorBuilder: (_, _) => const SizedBox(width: 8),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('★ favourites only'),
                selected: _favoritesOnly,
                onSelected: (v) => setState(() => _favoritesOnly = v),
              ),
            ),
          ),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_courses.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('No courses - add one below'),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add course'),
              onPressed: _addCourse,
            ),
          ],
        ),
      );
    }
    if (_visibleCourses.isEmpty) {
      // Week 13 bonus Step 22: guard the empty day/filter combo.
      return const Center(child: Text('Nothing here — try another day'));
    }

    return _showGrid ? _buildGrid() : _buildList();
  }

  Widget _buildList() {
    final courses = _visibleCourses;

    // Note: Dismissible swipe-remove is kept in the list view only —
    // it does not work well in the grid view.
    // Exercise answer: drag-to-reorder (ReorderableListView) conflicts with the
    // long-press bottom sheet because both listen for the same long-press gesture.
    return ListView.builder(
      itemCount: courses.length,
      itemBuilder: (context, index) {
        final course = courses[index];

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
                    content: Text(
                      '${course.code} is enrolled — remove anyway?',
                    ),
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
            final removed = course;
            final actualIndex = _courses.indexWhere(
              (c) => c.code == course.code,
            );
            if (actualIndex != -1) {
              _courses.removeAt(actualIndex);
            }
            setState(() {});
            _persistDelete(removed.code); // homework 1: swipe-remove -> DB
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${removed.code} removed'),
                action: SnackBarAction(
                  label: 'UNDO',
                  onPressed: () {
                    setState(
                      () => _courses.insert(
                        actualIndex.clamp(0, _courses.length),
                        removed,
                      ),
                    );
                    _persistCourse(removed); // undo re-inserts the row
                  },
                ),
              ),
            );
          },
          child: ListTile(
            tileColor: index.isOdd
                ? Colors.black.withValues(alpha: 0.03)
                : null,
            leading: Icon(
              course.enrolled ? Icons.check_circle : course.icon,
              color: course.enrolled
                  ? Colors.green
                  : Theme.of(context).colorScheme.primary,
            ),
            title: Text(course.code),
            subtitle: Text(
              '${course.name} · ${course.day} · ${course.lecturer}',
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
                  color: course.reminderOn
                      ? Theme.of(context).colorScheme.primary
                      : null,
                  tooltip: course.reminderOn
                      ? 'Cancel class reminder'
                      : 'Remind 15 min before class',
                  onPressed: () => _toggleReminder(context, course),
                ),
                IconButton(
                  icon: Icon(
                    course.isFavorite ? Icons.star : Icons.star_border,
                    color: course.isFavorite ? Colors.amber : null,
                  ),
                  onPressed: () => _toggleFavorite(course),
                ),
              ],
            ),
            onTap: () async {
              final tapped = course;
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CourseDetailScreen(course: tapped),
                ),
              );
              if (result == true) {
                setState(
                  () => _courses.removeWhere((c) => c.code == tapped.code),
                );
                _persistDelete(tapped.code);
              } else if (result is Course) {
                final i = _courses.indexWhere((c) => c.code == tapped.code);
                if (i != -1) {
                  setState(() => _courses[i] = result);
                  _persistCourse(result); // edited course -> DB
                }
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
                        _toggleFavorite(course);
                        Navigator.pop(context); // close the menu
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.school),
                      title: const Text('Toggle enrolled'),
                      onTap: () {
                        _toggleEnrolled(course);
                        Navigator.pop(context); // close the menu
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.delete),
                      title: const Text('Remove'),
                      onTap: () {
                        final i = _courses.indexWhere(
                          (c) => c.code == course.code,
                        );
                        if (i != -1) {
                          _courses.removeAt(i);
                          setState(() {});
                          _persistDelete(course.code);
                        }
                        Navigator.pop(context); // close the menu
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGrid() {
    final courses = _visibleCourses;

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.85,
      ),
      itemCount: courses.length,
      itemBuilder: (context, index) {
        final course = courses[index];

        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () async {
              final tapped = course;
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CourseDetailScreen(course: tapped),
                ),
              );
              if (result == true) {
                setState(
                  () => _courses.removeWhere((c) => c.code == tapped.code),
                );
                _persistDelete(tapped.code);
              } else if (result is Course) {
                final i = _courses.indexWhere((c) => c.code == tapped.code);
                if (i != -1) {
                  setState(() => _courses[i] = result);
                  _persistCourse(result); // edited course -> DB
                }
              }
            },
            onLongPress: () => _confirmRemove(course),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        course.enrolled ? Icons.check_circle : course.icon,
                        color: course.enrolled
                            ? Colors.green
                            : Theme.of(context).colorScheme.primary,
                      ),
                      const Spacer(),
                      IconButton(
                        iconSize: 20,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          course.enrolled
                              ? Icons.school
                              : Icons.school_outlined,
                        ),
                        color: course.enrolled ? Colors.green : null,
                        tooltip: 'Toggle enrolled',
                        onPressed: () => _toggleEnrolled(course),
                      ),
                      IconButton(
                        iconSize: 20,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          course.isFavorite ? Icons.star : Icons.star_border,
                        ),
                        color: course.isFavorite ? Colors.amber : null,
                        onPressed: () => _toggleFavorite(course),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    course.code,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    course.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  Text(course.day),
                  Text(course.time),
                  Text(course.lecturer),
                  Text('${course.creditHours} CH'),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
