import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  late List<Course> _courses;

  // HW1: which day to show ('All' = every day)
  String _dayFilter = 'All';
  static const _filterDays = [
    'All', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'
  ];

  // HW3: show only starred courses?
  bool _favouritesOnly = false;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses); // our own copy, safe to change
  }

  // The list on screen can be filtered, so a row's index no longer matches
  // its place in _courses. These methods take the Course itself and look up
  // its real position in _courses.
  void _toggleFavorite(Course course) {
    final i = _courses.indexOf(course);
    if (i == -1) return;
    setState(() {
      _courses[i] = course.copyWith(isFavorite: !course.isFavorite);
    });
  }

  void _toggleEnrolled(Course course) {
    final i = _courses.indexOf(course);
    if (i == -1) return;
    setState(() {
      _courses[i] = course.copyWith(enrolled: !course.enrolled);
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => const AddCourseDialog(),
    );
    if (course == null) return; // the user cancelled, so do nothing
    setState(() => _courses.add(course));
  }

  Future<void> _openDetail(Course course) async {
    final removed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );
    if (removed == true) {
      setState(() => _courses.remove(course));
    }
  }

  // HW2: long-press -> "Are you sure?" -> remove
  Future<void> _confirmRemove(Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove course?'),
        content: Text('Are you sure you want to remove ${course.code}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() => _courses.remove(course));
    }
  }

  // Week 9: removing by swipe. Remember WHAT and WHERE, so UNDO can put it back.
  void _removeWithUndo(Course course) {
    final i = _courses.indexOf(course);
    if (i == -1) return;
    final removed = _courses.removeAt(i);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${removed.code} removed'),
      action: SnackBarAction(
        label: 'UNDO',
        onPressed: () => setState(
            () => _courses.insert(i.clamp(0, _courses.length), removed)),
      ),
    ));
  }

  // Week 9: ask first, but only for enrolled courses
  Future<bool> _confirmSwipe(Course course) async {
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
  }

  // Week 9: long-press menu (replaces the Week 5 long-press dialog;
  // its "Remove" still asks "Are you sure?" first)
  void _showRowMenu(Course course) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.star),
            title: const Text('Toggle favourite'),
            onTap: () {
              _toggleFavorite(course);
              Navigator.pop(sheetContext); // close the menu
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete),
            title: const Text('Remove'),
            onTap: () {
              Navigator.pop(sheetContext); // close the menu
              _confirmRemove(course);
            },
          ),
        ]),
      ),
    );
  }

  // Week 10 Step 13: next time this class starts (ignores the day for now)
  DateTime _nextOccurrence(String day, String time) {
    final parts = time.split(':');
    final now = DateTime.now();
    var when = DateTime(now.year, now.month, now.day, int.parse(parts[0]),
        int.parse(parts[1]));
    // crude: if that time already passed today -> tomorrow
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    return when;
  }

  // Week 10 Step 15: bell on -> schedule 15 min before class; bell off -> cancel
  Future<void> _toggleReminder(Course course) async {
    if (course.time.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${course.code} has no class time set yet')));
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
    final i = _courses.indexOf(course);
    if (i == -1) return;
    setState(() =>
        _courses[i] = course.copyWith(reminderOn: !course.reminderOn));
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

    // HW1 + HW3: the filtered view. Same _courses, just fewer rows shown.
    final shown = _courses
        .where((c) => _dayFilter == 'All' || c.day == _dayFilter)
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
              ),
            ),
          ),
          // HW1 + HW3: the filter chips
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                FilterChip(
                  label: const Text('★ Favourites only'),
                  selected: _favouritesOnly,
                  onSelected: (v) => setState(() => _favouritesOnly = v),
                ),
                const SizedBox(width: 8),
                for (final d in _filterDays) ...[
                  ChoiceChip(
                    label: Text(d == 'All' ? 'All days' : d.substring(0, 3)),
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
                        : 'No classes! Alhamdulillah :)'),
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
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: shown.length,
                        itemBuilder: (context, index) {
                          final course = shown[index];
                          // Swipe-to-remove is in the LIST view only:
                          // Dismissible doesn't work well inside a grid.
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
                            confirmDismiss: (_) => _confirmSwipe(course),
                            onDismissed: (_) => _removeWithUndo(course),
                            child: ListTile(
                              tileColor: index.isOdd
                                  ? Colors.black.withValues(alpha: 0.03)
                                  : null,
                              // tap the round icon to enroll / un-enroll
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
                              subtitle: Text('${course.name} · ${course.day}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Week 10: the reminder bell
                                  IconButton(
                                    icon: Icon(course.reminderOn
                                        ? Icons.notifications_active
                                        : Icons.notifications_none),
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