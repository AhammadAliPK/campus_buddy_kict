import 'dart:math';

import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/services/course_reminders.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;

  // Week 11 homework 1: the courses come from SQLite (the table is filled
  // with sampleCourses the first time it is created).
  List<Course> _courses = [];
  bool _loading = true;
  bool _dbOk = false; // false = no database (widget tests): nothing is saved

  // "Which day am I free?" — null shows every course.
  String? _dayFilter;

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

  // 0.5 -> "0.5", 3.0 -> "3"
  String _ch(double ch) => ch == ch.truncate() ? '${ch.toInt()}' : '$ch';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    List<Course> loaded;
    var ok = true;
    try {
      loaded = await NotesDb.instance.listCourses();
    } catch (_) {
      // No database on this platform: work on a copy of the samples in memory.
      loaded = List.of(sampleCourses);
      ok = false;
    }
    if (!mounted) return;
    setState(() {
      _courses = loaded;
      _dbOk = ok;
      _loading = false;
    });
  }

  /// Runs one database write. The screen has already changed, so a failed
  /// write only shows a message instead of undoing what the user did.
  Future<void> _write(Future<void> Function(NotesDb db) op) async {
    if (!_dbOk) return;
    try {
      await op(NotesDb.instance);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  // Replace, don't edit: swap the course for a copy with one difference.
  // Star, enrol, bell and edit all come through here, so all are saved.
  void _replace(Course old, Course updated) {
    setState(() {
      final i = _courses.indexWhere((c) => identical(c, old));
      _courses[i] = updated;
    });
    _write((db) => db.updateCourse(updated));
  }

  // Removed for good (detail screen delete, or swipe): row and bell go.
  void _forget(Course course) {
    if (course.reminderOn) CourseReminders.cancel(course);
    _write((db) => db.deleteCourse(course.code));
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (context) => const AddCourseDialog(),
    );
    if (course == null) return;
    // Dismissible/Reorderable rows are keyed by code, so codes must be unique.
    if (_courses.any((c) => c.code == course.code)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('${course.code} is already in your list')),
        );
      return;
    }
    setState(() => _courses = [..._courses, course]);
    _write((db) => db.insertCourse(course, _courses.length - 1));
  }

  // Capture the course (not its position) before awaiting: the list may be
  // filtered, so an index into `shown` is not an index into _courses.
  Future<void> _openDetail(Course course) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );
    if (result == true) {
      setState(() => _courses.removeAt(_courses.indexOf(course)));
      _forget(course);
    } else if (result is Course) {
      _replace(course, result); // edited copy; null (back) changes nothing
    }
  }

  // Remove a swiped course but keep it so UNDO can put it back. The list may
  // be filtered, so find the position in _courses (not in `shown`).
  void _removeWithUndo(Course course) {
    final index = _courses.indexWhere((c) => identical(c, course));
    if (index < 0) return;
    setState(() => _courses.removeAt(index));
    _forget(course);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${course.code} removed'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () {
              setState(
                () => _courses.insert(min(index, _courses.length), course),
              );
              // Put the row back where it was, and its bell too.
              final order = List.of(_courses);
              _write((db) async {
                await db.insertCourse(course, 0);
                await db.saveCourseOrder(order);
              });
              if (course.reminderOn) CourseReminders.schedule(course);
            },
          ),
          duration: const Duration(seconds: 4),
        ),
      );
  }

  // Week 9: long-press a row for a menu of quick actions.
  Future<void> _showMenu(Course course) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                course.code,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(course.name),
            ),
            ListTile(
              leading: Icon(course.starred ? Icons.star_border : Icons.star),
              title: const Text('Toggle favourite'),
              onTap: () {
                Navigator.pop(sheetContext);
                _replace(course, course.copyWith(starred: !course.starred));
              },
            ),
            ListTile(
              leading: Icon(
                course.enrolled
                    ? Icons.check_box_outline_blank
                    : Icons.check_box,
              ),
              title: Text(course.enrolled ? 'Unenrol' : 'Enrol'),
              onTap: () {
                Navigator.pop(sheetContext);
                _replace(course, course.copyWith(enrolled: !course.enrolled));
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              enabled: !course.enrolled,
              subtitle: course.enrolled ? const Text('Unenrol first') : null,
              onTap: () {
                Navigator.pop(sheetContext);
                _removeWithUndo(course);
              },
            ),
          ],
        ),
      ),
    );
  }

  // Exercise: ReorderableListView hands us positions in `shown` (the filtered
  // list). Translate them to positions in _courses so reordering also works
  // while a day filter is on. onReorderItem already adjusts newIndex for the
  // removal (the old `if (newIndex > oldIndex) newIndex--` is not needed).
  void _reorderCourses(List<Course> shown, int oldIndex, int newIndex) {
    setState(() {
      final moved = shown[oldIndex];
      final rest = [
        for (final c in shown)
          if (!identical(c, moved)) c,
      ];
      _courses.removeWhere((c) => identical(c, moved));
      if (newIndex < rest.length) {
        final at = _courses.indexWhere((c) => identical(c, rest[newIndex]));
        _courses.insert(at, moved);
      } else if (rest.isEmpty) {
        _courses.add(moved);
      } else {
        final at = _courses.indexWhere((c) => identical(c, rest.last));
        _courses.insert(at + 1, moved);
      }
    });
    final order = List.of(_courses);
    _write((db) => db.saveCourseOrder(order));
  }

  // Week 10 (Step 15): bell on -> cancel; bell off -> schedule 15 min before.
  // The scheduling itself lives in services/course_reminders.dart, shared
  // with the restore that runs when the app starts (Week 11 homework 2).
  Future<void> _toggleReminder(Course course) async {
    if (course.reminderOn) {
      await CourseReminders.cancel(course);
    } else {
      // Homework 2: notifications denied -> say how to fix it, don't fail silently.
      if (!await ReminderService.ensureAllowed(context)) return;
      if (!await CourseReminders.schedule(course)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                '${course.code} has no class time yet — '
                'edit it to add one',
              ),
            ),
          );
        return;
      }
    }
    if (!mounted) return;
    _replace(course, course.copyWith(reminderOn: !course.reminderOn));
  }

  // Exercise: confirmation is a whole screen that pops true / false.
  Future<void> _clearFavourites() async {
    final yes = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const ConfirmScreen(message: 'Clear all your starred courses?'),
      ),
    );
    if (yes == true) {
      final cleared = [
        for (final c in _courses)
          if (c.starred) c.copyWith(starred: false),
      ];
      setState(() {
        _courses = [
          for (final c in _courses) c.starred ? c.copyWith(starred: false) : c,
        ];
      });
      _write((db) async {
        for (final c in cleared) {
          await db.updateCourse(c);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    double totalCh = 0;
    double enrolledCh = 0;
    int enrolledCount = 0;
    for (final c in _courses) {
      totalCh = totalCh + c.creditHours;
      if (c.enrolled) {
        enrolledCh = enrolledCh + c.creditHours;
        enrolledCount = enrolledCount + 1;
      }
    }

    final dayFilter = _dayFilter;
    final shown = dayFilter == null
        ? _courses
        : _courses.where((c) => c.day.contains(dayFilter)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.star_border_purple500),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCourse,
        icon: const Icon(Icons.add),
        label: const Text('Add course'),
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Text(
                    '${_courses.length} courses · ${_ch(totalCh)} credit hours',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Enrolled: $enrolledCount · ${_ch(enrolledCh)} credit hours',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _dayFilter == null,
                  onSelected: (_) => setState(() => _dayFilter = null),
                ),
                for (final day in _days) ...[
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(day),
                    selected: _dayFilter == day,
                    onSelected: (_) => setState(() => _dayFilter = day),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _courses.isEmpty
                // Homework 2: every course removed (swiped away) -> empty state.
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.school_outlined, size: 56),
                        const SizedBox(height: 12),
                        const Text('No courses — add one below'),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _addCourse, // the Week 5 add popup
                          icon: const Icon(Icons.add),
                          label: const Text('Add course'),
                        ),
                      ],
                    ),
                  )
                : shown.isEmpty
                ? const Center(child: Text('No classes! Alhamdulillah :)'))
                : _isGrid
                // Note: swipe-to-remove (Dismissible) is list view only; it
                // does not work well in the grid.
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, // two cards per row
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemCount: shown.length,
                    itemBuilder: (context, index) {
                      final course = shown[index];
                      return Card(
                        child: Stack(
                          children: [
                            Center(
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
                            Positioned(
                              top: 0,
                              right: 0,
                              child: IconButton(
                                tooltip: 'Star',
                                icon: Icon(
                                  course.starred
                                      ? Icons.star
                                      : Icons.star_border,
                                ),
                                color: course.starred
                                    ? Colors.amber.shade700
                                    : null,
                                onPressed: () => _replace(
                                  course,
                                  course.copyWith(starred: !course.starred),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  )
                // Exercise answer: YES, drag-to-reorder conflicts with the
                // long-press bottom sheet. Both start from a long-press, and
                // the ListTile's own onLongPress sits deeper in the tree, so
                // it wins the gesture arena: the sheet opens and the row
                // never starts dragging (confirmed in a widget test).
                // Swipe-remove does not fight reordering: Dismissible reads
                // horizontal drags, reordering reads vertical ones.
                : ReorderableListView.builder(
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: shown.length,
                    onReorderItem: (oldIndex, newIndex) =>
                        _reorderCourses(shown, oldIndex, newIndex),
                    itemBuilder: (context, index) {
                      final course = shown[index];
                      final tile = ListTile(
                        tileColor: index.isOdd
                            ? Colors.black.withValues(alpha: 0.03)
                            : null,
                        // Week 9: double-tap the avatar to star. (Not on the
                        // whole row: its own onTap would win the arena.)
                        leading: GestureDetector(
                          onDoubleTap: () => _replace(
                            course,
                            course.copyWith(starred: !course.starred),
                          ),
                          child: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Icon(
                              course.icon,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            ),
                          ),
                        ),
                        title: Text(course.code),
                        subtitle: Text(
                          '${course.name}\n'
                          '${course.day} · ${course.time} · ${course.venue}\n'
                          'Instructor: ${course.instructor ?? 'TBA'}',
                        ),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${_ch(course.creditHours)} CH'),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: () => _replace(
                                    course,
                                    course.copyWith(starred: !course.starred),
                                  ),
                                  child: Icon(
                                    course.starred
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: course.starred
                                        ? Colors.amber.shade700
                                        : null,
                                  ),
                                ),
                                // Week 10: class reminder bell.
                                IconButton(
                                  tooltip: course.reminderOn
                                      ? 'Cancel reminder'
                                      : 'Remind me 15 min before',
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    course.reminderOn
                                        ? Icons.notifications_active
                                        : Icons.notifications_none,
                                  ),
                                  color: course.reminderOn
                                      ? Theme.of(context).colorScheme.primary
                                      : null,
                                  onPressed: () => _toggleReminder(course),
                                ),
                                Checkbox(
                                  value: course.enrolled,
                                  visualDensity: VisualDensity.compact,
                                  onChanged: (v) => _replace(
                                    course,
                                    course.copyWith(enrolled: v ?? false),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        onTap: () => _openDetail(course),
                        onLongPress: () => _showMenu(course),
                      );
                      // Week 9: swipe left to remove, with UNDO.
                      return Dismissible(
                        // Key by the course code, never the index (_addCourse
                        // refuses duplicate codes, so it stays unique).
                        key: ValueKey(course.code),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red.shade400,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        // Enrolled course -> ask first; others go silently.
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
                              false; // tapped outside -> treat as "Keep"
                        },
                        onDismissed: (_) => _removeWithUndo(course),
                        child: tile,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
