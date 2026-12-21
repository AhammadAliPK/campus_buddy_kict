import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import '../add_course_dialog.dart';
import '../models/course.dart';
import '../services/notes_db.dart';
import '../services/reminder_service.dart';
import '../services/reminder_times.dart';
import 'clear_favourites_screen.dart';
import 'course_detail_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() =>
      _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final _db = NotesDb.instance;

  List<Course> _courses = [];

  bool _loading = true;
  bool _failed = false;
  bool _busy = false;

  bool _grid = false;
  bool _favourites = false;

  @override
  void initState() {
    super.initState();

    _load();
  }

  void _message(
    String text, [
    SnackBarAction? action,
  ]) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: action,
        ),
      );
  }

  // Week 10: schedule a class reminder.
  Future<void> _schedule(
    Course c, {
    bool announce = false,
  }) async {
    final when = ReminderTimes.classReminder(
      c.day,
      c.time,
      tz.TZDateTime.now(tz.local),
    );

    await ReminderService.schedule(
      ReminderService.courseId(c.code),
      c.code,
      '${c.name} starts in 15 minutes',
      when,
    );

    if (announce) {
      final stamp = when.toString().substring(0, 16);

      _message(
        '${c.code} reminder set for $stamp',
      );
    }
  }

  // Assignment 8: load saved courses and restore reminders.
  Future<void> _load() async {
    setState(() => _loading = true);

    try {
      _courses = await _db.loadCourses();

      _failed = false;
    } catch (e) {
      _failed = true;

      debugPrint('Courses: $e');
    }

    if (!mounted) return;

    if (!_failed && _courses.any((c) => c.reminderOn)) {
      try {
        if (await ReminderService.allowed()) {
          for (final c in _courses.where(
            (c) => c.reminderOn,
          )) {
            try {
              await _schedule(c);
            } catch (e) {
              _message(
                'Could not restore the reminder for ${c.code}.',
              );
            }
          }
        } else {
          _message(ReminderService.settingsMessage);
        }
      } catch (e) {
        _message('Could not start notifications.');
      }
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  // Save the current course list to SQLite.
  Future<bool> _save(
    List<Course> next, {
    Course? old,
    Course? fresh,
  }) async {
    if (_busy) return false;

    final previous = _courses;

    setState(() {
      _courses = next;
      _busy = true;
    });

    try {
      await _db.saveCourses(next);
    } catch (e) {
      if (mounted) {
        setState(() {
          _courses = previous;
          _busy = false;
        });

        _message(
          'Could not save the courses. Please retry.',
        );
      }

      return false;
    }

    try {
      // Cancel reminders for removed or renamed courses.
      if (old != null &&
          old.reminderOn &&
          (fresh == null ||
              !fresh.reminderOn ||
              old.code != fresh.code)) {
        await ReminderService.cancel(
          ReminderService.courseId(old.code),
        );
      }

      // Schedule or update an enabled reminder.
      if (fresh != null && fresh.reminderOn) {
        if (await ReminderService.allowed()) {
          await _schedule(
            fresh,
            announce: true,
          );
        } else {
          _message(ReminderService.settingsMessage);
        }
      }
    } catch (e) {
      _message(
        'Course saved, but check the reminder. '
        '${ReminderService.settingsMessage}',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }

    return true;
  }

  // Toggle and save reminder status.
  Future<void> _bell(Course c) async {
    try {
      final allowed = await ReminderService.allowed();

      if (!mounted || _busy || !_courses.contains(c)) {
        return;
      }

      if (!c.reminderOn && !allowed) {
        _message(ReminderService.settingsMessage);
        return;
      }

      if (!c.reminderOn && c.time == 'TBA') {
        _message('Edit the class time first.');
        return;
      }

      final updated = c.copyWith(
        reminderOn: !c.reminderOn,
      );

      final next = [..._courses];

      next[_courses.indexOf(c)] = updated;

      final saved = await _save(
        next,
        old: c,
        fresh: updated,
      );

      if (saved && !updated.reminderOn) {
        _message(
          allowed
              ? '${c.code} reminder off.'
              : ReminderService.settingsMessage,
        );
      }
    } catch (e) {
      _message(ReminderService.settingsMessage);
    }
  }

  // Toggle and save favourite status.
  void _star(Course c) {
    final next = [..._courses];

    next[next.indexOf(c)] = c.copyWith(
      isFavorite: !c.isFavorite,
    );

    _save(next);
  }

  // Week 9: confirm enrolled course removal.
  Future<bool> _confirm(Course c) async {
    if (!c.enrolled) return true;

    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text(
              'Remove enrolled course?',
            ),

            content: Text(
              'You are enrolled in ${c.code}. Remove it?',
            ),

            actions: [
              TextButton(
                onPressed: () => Navigator.pop(
                  ctx,
                  false,
                ),
                child: const Text('Keep'),
              ),

              FilledButton(
                onPressed: () => Navigator.pop(
                  ctx,
                  true,
                ),
                child: const Text('Remove'),
              ),
            ],
          ),
        ) ??
        false;
  }

  // Remove a course and allow UNDO.
  Future<void> _remove(Course c) async {
    final i = _courses.indexOf(c);

    if (i < 0) return;

    final next = [..._courses];

    next.removeAt(i);

    final saved = await _save(
      next,
      old: c,
    );

    if (!saved || !mounted) return;

    _message(
      '${c.code} removed',

      SnackBarAction(
        label: 'UNDO',

        onPressed: () {
          if (!mounted ||
              _courses.any((x) => x.code == c.code)) {
            return;
          }

          final restored = [..._courses];

          restored.insert(
            i > restored.length ? restored.length : i,
            c,
          );

          _save(
            restored,
            fresh: c,
          );
        },
      ),
    );
  }

  // Week 9: long-press bottom sheet.
  Future<void> _menu(Course c) async {
    final choice = await showModalBottomSheet<String>(
      context: context,

      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            ListTile(
              leading: const Icon(Icons.star),

              title: const Text('Toggle favourite'),

              onTap: () => Navigator.pop(ctx, 'star'),
            ),

            ListTile(
              leading: const Icon(Icons.delete),

              title: const Text('Remove'),

              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;

    if (choice == 'star') {
      _star(c);
    }

    if (choice == 'remove' &&
        await _confirm(c) &&
        mounted) {
      await _remove(c);
    }
  }

  // Open course details and save edited information.
  Future<void> _details(Course c) async {
    final result = await Navigator.push<Object?>(
      context,

      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(
          course: c,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _remove(c);
      return;
    }

    if (result is! Course) return;

    if (_courses.any(
      (x) => x != c && x.code == result.code,
    )) {
      _message('That course code already exists.');
      return;
    }

    final updated = result.copyWith(
      reminderOn: c.reminderOn && result.time != 'TBA',
    );

    final next = [..._courses];

    next[_courses.indexOf(c)] = updated;

    await _save(
      next,
      old: c,
      fresh: updated,
    );
  }

  // Add and save a new course.
  Future<void> _add() async {
    final c = await showDialog<Course>(
      context: context,

      builder: (_) => AddCourseDialog(
        existingCodes: _courses
            .map((c) => c.code)
            .toList(),
      ),
    );

    if (!mounted || c == null) return;

    _favourites = false;

    await _save([
      ..._courses,
      c,
    ]);
  }

  // Clear all favourite courses.
  Future<void> _clear() async {
    final yes = await Navigator.push<bool>(
      context,

      MaterialPageRoute(
        builder: (_) => const ClearFavouritesScreen(),
      ),
    );

    if (mounted && yes == true) {
      await _save([
        for (final c in _courses)
          c.copyWith(isFavorite: false),
      ]);
    }
  }

  Widget _row(Course c, int index) {
    return Dismissible(
      key: ValueKey(c.code),

      direction: DismissDirection.endToStart,

      confirmDismiss: (_) => _confirm(c),

      onDismissed: (_) => _remove(c),

      background: Container(
        color: Colors.red,

        alignment: Alignment.centerRight,

        padding: const EdgeInsets.only(right: 24),

        child: const Icon(
          Icons.delete,
          color: Colors.white,
        ),
      ),

      child: ListTile(
        onTap: () => _details(c),

        onLongPress: () => _menu(c),

        tileColor: index.isOdd
            ? Colors.black.withValues(alpha: 0.03)
            : null,

        leading: CircleAvatar(
          child: Icon(
            c.enrolled ? Icons.check_circle : c.icon,

            color: c.enrolled ? Colors.green : null,
          ),
        ),

        title: Text(c.code),

        subtitle: Text(
          '${c.name}\n'
          '${c.day} ${c.time} · ${c.venue}\n'
          '${c.instructor ?? "TBA"}',
        ),

        trailing: Row(
          mainAxisSize: MainAxisSize.min,

          children: [
            // Week 10: reminder bell.
            IconButton(
              tooltip: c.reminderOn
                  ? 'Cancel reminder'
                  : 'Remind me 15 minutes before class',

              icon: Icon(
                c.reminderOn
                    ? Icons.notifications_active
                    : Icons.notifications_none,
              ),

              onPressed: () => _bell(c),
            ),

            IconButton(
              icon: Icon(
                c.isFavorite
                    ? Icons.star
                    : Icons.star_border,

                color: c.isFavorite ? Colors.amber : null,
              ),

              onPressed: () => _star(c),
            ),

            ReorderableDelayedDragStartListener(
              index: index,

              child: const Padding(
                padding: EdgeInsets.all(8),

                child: Icon(Icons.drag_handle),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list() {
    if (_courses.isEmpty) {
      return Center(
        child: FilledButton.icon(
          onPressed: _add,

          icon: const Icon(Icons.add),

          label: const Text('Add course'),
        ),
      );
    }

    if (_grid) {
      return GridView.count(
        crossAxisCount: 2,

        padding: const EdgeInsets.all(8),

        children: [
          for (final c in _courses)
            Card(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,

                children: [
                  Icon(
                    c.icon,
                    size: 40,
                  ),

                  Text(
                    c.code,

                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Text(
                    c.name,

                    maxLines: 1,

                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
        ],
      );
    }

    final shown = _courses
        .asMap()
        .entries
        .where(
          (e) => !_favourites || e.value.isFavorite,
        )
        .toList();

    if (shown.isEmpty) {
      return const Center(
        child: Text('No favourite courses.'),
      );
    }

    // Week 9: drag to reorder.
    // Week 11: save the updated order.
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,

      itemCount: shown.length,

      itemBuilder: (_, i) => _row(
        shown[i].value,
        i,
      ),

      onReorderItem: (from, to) {
        final visible = shown
            .map((e) => e.value)
            .toList();

        final moved = visible.removeAt(from);

        visible.insert(to, moved);

        final next = [..._courses];

        for (var i = 0; i < shown.length; i++) {
          next[shown[i].key] = visible[i];
        }

        _save(next);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _courses.fold<int>(
      0,
      (sum, c) => sum + c.creditHours,
    );

    final enrolled = _courses
        .where((c) => c.enrolled)
        .fold<int>(
          0,
          (sum, c) => sum + c.creditHours,
        );

    return AbsorbPointer(
      absorbing: _busy || _loading,

      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Courses'),

          actions: [
            IconButton(
              icon: const Icon(Icons.add),

              onPressed: _failed ? null : _add,
            ),

            IconButton(
              icon: Icon(
                _grid ? Icons.list : Icons.grid_on,
              ),

              onPressed: () {
                setState(() => _grid = !_grid);
              },
            ),

            IconButton(
              icon: const Icon(Icons.star_outline),

              tooltip: 'Clear all favourites',

              onPressed: _failed ? null : _clear,
            ),
          ],
        ),

        body: _loading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : _failed
                ? Center(
                    child: FilledButton(
                      onPressed: _load,

                      child: const Text(
                        'Retry loading courses',
                      ),
                    ),
                  )
                : Column(
                    children: [
                      Card(
                        margin: const EdgeInsets.all(12),

                        child: Padding(
                          padding: const EdgeInsets.all(12),

                          child: Text(
                            '${_courses.length} courses · '
                            '$total credit hours\n'
                            'Enrolled: $enrolled CH',
                          ),
                        ),
                      ),

                      if (!_grid)
                        FilterChip(
                          label: const Text(
                            '★ Favourites only',
                          ),

                          selected: _favourites,

                          onSelected: (v) {
                            setState(() => _favourites = v);
                          },
                        ),

                      Expanded(
                        child: _list(),
                      ),
                    ],
                  ),
      ),
    );
  }
}