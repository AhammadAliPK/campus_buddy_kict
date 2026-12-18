import 'dart:async';

import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import '../add_course_dialog.dart';
import '../data/courses.dart';
import '../models/course.dart';
import '../services/reminder_service.dart';
import '../services/reminder_times.dart';
import 'clear_favourites_screen.dart';
import 'course_detail_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen>
    with WidgetsBindingObserver {
  final _courses = List<Course>.of(sampleCourses);

  final _busy = <String>{};

  bool _grid = false;
  bool _favourites = false;

  Timer? _timer;

  int _index(Course c) {
    return _courses.indexWhere((x) => x.code == c.code);
  }

  @override
  void initState() {
    super.initState();

    if (!ReminderService.supported) return;

    WidgetsBinding.instance.addObserver(this);

    _sync();

    // Refresh bell icons when scheduled reminders expire.
    _timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (_courses.any((c) => c.reminderOn)) {
          _sync();
        }
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sync();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();

    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  // Check which notifications are still scheduled.
  Future<void> _sync() async {
    try {
      final ids = await ReminderService.pendingIds();

      if (!mounted) return;

      setState(() {
        for (var i = 0; i < _courses.length; i++) {
          final c = _courses[i];

          if (_busy.contains(c.code)) continue;

          final on = ids.contains(
            ReminderService.courseId(c.code),
          );

          if (on != c.reminderOn) {
            _courses[i] = c.copyWith(
              reminderOn: on,
            );
          }
        }
      });
    } catch (e) {
      debugPrint('Could not read reminders: $e');
    }
  }

  void _message(String text, [SnackBarAction? action]) {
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

  // Week 10: schedule or cancel a class reminder.
  Future<void> _bell(Course c) async {
    if (_busy.contains(c.code)) return;

    setState(() => _busy.add(c.code));

    final id = ReminderService.courseId(c.code);

    try {
      final allowed = await ReminderService.allowed();

      if (!mounted) return;

      if (c.reminderOn) {
        await ReminderService.cancel(id);

        _message(
          allowed
              ? '${c.code} reminder off.'
              : ReminderService.settingsMessage,
        );
      } else {
        // Assignment 8: permission-denied handling.
        if (!allowed) {
          _message(ReminderService.settingsMessage);
          return;
        }

        if (c.time == 'TBA') {
          _message(
            'Open this course and edit its class time first.',
          );
          return;
        }

        // In-class exercise: use the correct weekday.
        final when = ReminderTimes.classReminder(
          c.day,
          c.time,
          tz.TZDateTime.now(tz.local),
        );

        await ReminderService.schedule(
          id,
          c.code,
          '${c.name} starts in 15 minutes',
          when,
        );

        final stamp = when.toString().substring(0, 16);

        _message(
          '${c.code} reminder set for $stamp',
        );
      }

      if (!mounted) return;

      final i = _index(c);

      if (i < 0) {
        await ReminderService.cancel(id);
        return;
      }

      setState(() {
        _courses[i] = _courses[i].copyWith(
          reminderOn: !c.reminderOn,
        );
      });
    } on FormatException catch (e) {
      _message(e.message);
    } catch (e) {
      _message(
        'Could not update reminder. '
        '${ReminderService.settingsMessage}',
      );
    } finally {
      if (mounted) {
        setState(() => _busy.remove(c.code));
      }
    }
  }

  void _star(Course c) {
    final i = _index(c);

    if (i < 0) return;

    setState(() {
      _courses[i] = _courses[i].copyWith(
        isFavorite: !_courses[i].isFavorite,
      );
    });
  }

  // Week 9: confirm removal of an enrolled course.
  Future<bool> _confirm(Course c) async {
    if (!c.enrolled) return true;

    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Remove enrolled course?'),
            content: Text(
              'You are enrolled in ${c.code}. Remove it?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Keep'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Remove'),
              ),
            ],
          ),
        ) ??
        false;
  }

  // Cancel a reminder when a course is removed or edited.
  Future<void> _cancelOld(Course c) async {
    if (!c.reminderOn) return;

    try {
      await ReminderService.cancel(
        ReminderService.courseId(c.code),
      );
    } catch (e) {
      _message(
        'Could not cancel the old reminder for ${c.code}.',
      );
    }
  }

  // Week 9: remove a course and provide an UNDO action.
  void _remove(Course c) {
    final i = _index(c);

    if (i < 0) return;

    final old = _courses[i];

    setState(() => _courses.removeAt(i));

    final cancelled = _cancelOld(old);

    _message(
      '${old.code} removed',
      SnackBarAction(
        label: 'UNDO',
        onPressed: () async {
          await cancelled;

          if (!mounted || _index(old) >= 0) return;

          final restored = old.copyWith(
            reminderOn: false,
          );

          setState(() {
            _courses.insert(
              i > _courses.length ? _courses.length : i,
              restored,
            );
          });

          if (old.reminderOn) {
            await _bell(restored);
          }
        },
      ),
    );
  }

  // Week 9: long-press bottom sheet.
  Future<void> _menu(Course c) async {
    final action = await showModalBottomSheet<String>(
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

    if (action == 'star') {
      _star(c);
    }

    if (action == 'remove' && await _confirm(c) && mounted) {
      _remove(c);
    }
  }

  // Open the course details and receive edited information.
  Future<void> _details(Course c) async {
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: c),
      ),
    );

    if (!mounted) return;

    final i = _index(c);

    if (i < 0) return;

    if (result == true) {
      _remove(c);
      return;
    }

    if (result is! Course) return;

    final old = _courses[i];

    if (_courses.any(
      (x) => x != old && x.code == result.code,
    )) {
      _message('That course code already exists.');
      return;
    }

    final changed =
        old.code != result.code ||
        old.name != result.name ||
        old.day != result.day ||
        old.time != result.time;

    final updated = result.copyWith(
      reminderOn: old.reminderOn && !changed,
    );

    setState(() => _courses[i] = updated);

    // Reschedule the reminder if the timetable changes.
    if (changed && old.reminderOn) {
      await _cancelOld(old);

      if (mounted && _courses.contains(updated)) {
        await _bell(updated);
      }
    }
  }

  Future<void> _add() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(),
      ),
    );

    if (!mounted || course == null) return;

    setState(() {
      _courses.add(course);
      _favourites = false;
    });
  }

  Future<void> _clear() async {
    final yes = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ClearFavouritesScreen(),
      ),
    );

    if (!mounted || yes != true) return;

    setState(() {
      for (var i = 0; i < _courses.length; i++) {
        _courses[i] = _courses[i].copyWith(
          isFavorite: false,
        );
      }
    });
  }

  Widget _row(Course c, int index) {
    final busy = _busy.contains(c.code);

    return Dismissible(
      key: ValueKey(c.code),

      direction: busy
          ? DismissDirection.none
          : DismissDirection.endToStart,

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
        onTap: busy ? null : () => _details(c),

        onLongPress: busy ? null : () => _menu(c),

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
            // Week 10: class reminder bell.
            IconButton(
              tooltip: c.reminderOn
                  ? 'Cancel reminder'
                  : 'Remind me 15 minutes before class',
              icon: Icon(
                c.reminderOn
                    ? Icons.notifications_active
                    : Icons.notifications_none,
              ),
              onPressed: busy ? null : () => _bell(c),
            ),

            // Favourite button.
            IconButton(
              icon: Icon(
                c.isFavorite
                    ? Icons.star
                    : Icons.star_border,
                color: c.isFavorite ? Colors.amber : null,
              ),
              onPressed: () => _star(c),
            ),

            // Week 9: drag handle.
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
                  Icon(c.icon, size: 40),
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

    // Week 9 exercise: reorder courses.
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

        setState(() {
          for (var i = 0; i < shown.length; i++) {
            _courses[shown[i].key] = visible[i];
          }
        });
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _add,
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
            onPressed: _clear,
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
                '${_courses.length} courses · '
                '$total credit hours\n'
                'Enrolled: $enrolled CH',
              ),
            ),
          ),

          if (!_grid)
            FilterChip(
              label: const Text('★ Favourites only'),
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
    );
  }
}