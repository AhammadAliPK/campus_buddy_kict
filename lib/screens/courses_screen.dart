import 'dart:async';

import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/services/course_store.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key, this.store = const CourseStore()});

  final CourseStore store;

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  List<Course> _courses = [];
  bool _loadingCourses = true;
  bool _loadFailed = false;
  bool _savingCourses = false;
  final _busyReminders = <String>{};
  static const _leadTime = Duration(minutes: 15);

  bool get _canChangeCourses =>
      !_loadingCourses && !_loadFailed && !_savingCourses;

  Future<void> _loadCourses() async {
    setState(() {
      _loadingCourses = true;
      _loadFailed = false;
    });
    var pendingIds = <int>{};
    try {
      pendingIds = await ReminderService.pendingIds();
    } catch (error) {
      debugPrint('Could not read scheduled class reminders: $error');
    }

    try {
      final courses = await widget.store.load([
        for (final course in sampleCourses)
          course.copyWith(
            reminderOn: pendingIds.contains(
              ReminderService.courseId(course.code),
            ),
          ),
      ]);
      if (!mounted) return;
      final scheduledCourses = courses.where((course) => course.reminderOn);
      setState(() {
        _courses = courses;
        _loadingCourses = false;
        _busyReminders.addAll(scheduledCourses.map((course) => course.code));
      });
      unawaited(_restoreReminders(scheduledCourses));
    } catch (error) {
      debugPrint('Could not load courses: $error');
      if (!mounted) return;
      setState(() {
        _loadingCourses = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _restoreReminders(Iterable<Course> courses) async {
    for (final course in courses) {
      try {
        await _scheduleReminder(course);
      } catch (error) {
        debugPrint('Could not restore the reminder for ${course.code}: $error');
      } finally {
        if (mounted) setState(() => _busyReminders.remove(course.code));
      }
    }
  }

  Future<bool?> _scheduleReminder(Course course) async {
    final start = ReminderService.nextClass(
      course.day,
      course.time,
      DateTime.now().add(_leadTime),
    );
    if (start == null) return null;
    return ReminderService.schedule(
      id: ReminderService.courseId(course.code),
      title: course.code,
      body: '${course.name} starts in 15 minutes',
      when: start.subtract(_leadTime),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleReminder(String code) async {
    if (!_canChangeCourses || _busyReminders.contains(code)) return;
    final index = _courses.indexWhere((course) => course.code == code);
    if (index < 0) return;
    final course = _courses[index];
    final id = ReminderService.courseId(code);
    setState(() => _savingCourses = true);
    try {
      if (course.reminderOn) {
        await ReminderService.cancel(id);
      } else {
        final scheduled = await _scheduleReminder(course);
        if (scheduled != true) {
          if (mounted) {
            _showMessage(
              scheduled == null
                  ? 'This course needs a valid day and start time.'
                  : 'The reminder time has passed. Try again.',
            );
          }
          return;
        }
      }

      final updated = List.of(_courses);
      updated[index] = course.copyWith(reminderOn: !course.reminderOn);
      try {
        await _persistCourses(updated);
      } catch (_) {
        if (course.reminderOn) {
          await _scheduleReminder(course);
        } else {
          await ReminderService.cancel(id);
        }
        rethrow;
      }
    } on ReminderPermissionDenied catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (error) {
      if (mounted) _showMessage('Could not update the reminder for $code.');
    } finally {
      if (mounted) setState(() => _savingCourses = false);
    }
  }

  Future<void> _cancelRemovedReminder(String code) async {
    if (mounted) setState(() => _busyReminders.add(code));
    try {
      await ReminderService.cancel(ReminderService.courseId(code));
    } catch (error) {
      if (mounted) _showMessage('Could not cancel the reminder for $code.');
    } finally {
      if (mounted) setState(() => _busyReminders.remove(code));
    }
  }

  static const _dayOrder = {
    'Monday': 1,
    'Tuesday': 2,
    'Wednesday': 3,
    'Thursday': 4,
    'Friday': 5,
  };

  void _sortByDay(List<Course> courses) {
    courses.sort((a, b) {
      final dayA = _dayOrder[a.day] ?? 99;
      final dayB = _dayOrder[b.day] ?? 99;
      if (dayA != dayB) return dayA.compareTo(dayB);
      return a.time.compareTo(b.time);
    });
  }

  Future<void> _persistCourses(
    List<Course> courses, {
    bool dismissing = false,
  }) async {
    await widget.store.save(courses);
    if (mounted && !dismissing) setState(() => _courses = courses);
  }

  Future<bool> _saveCourses(
    List<Course> courses, {
    bool dismissing = false,
  }) async {
    if (!_canChangeCourses) return false;
    setState(() => _savingCourses = true);
    var saved = false;
    try {
      await _persistCourses(courses, dismissing: dismissing);
      saved = true;
      return true;
    } catch (error) {
      debugPrint('Could not save courses: $error');
      if (mounted) _showMessage('Could not save your courses. Try again.');
      return false;
    } finally {
      if (mounted && !(saved && dismissing)) {
        setState(() => _savingCourses = false);
      }
    }
  }

  Future<void> _toggleFavorite(String code) async {
    final index = _courses.indexWhere((course) => course.code == code);
    if (index < 0) return;
    final updated = List.of(_courses);
    updated[index] = updated[index].copyWith(
      isFavorite: !updated[index].isFavorite,
    );
    await _saveCourses(updated);
  }

  Future<void> _reorderCourses(int from, int to) async {
    if (!_canChangeCourses) return;
    final updated = List.of(_courses);
    final moved = updated.removeAt(from);
    updated.insert(to, moved);
    await _saveCourses(updated);
  }

  Future<bool> _confirmRemoval(Course course) async {
    if (!_canChangeCourses || _busyReminders.contains(course.code)) {
      return false;
    }
    if (!course.enrolled) return true;

    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Remove enrolled course?'),
            content: Text('${course.code} is enrolled. Remove it?'),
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

  Future<bool> _removeCourse(String code, {bool dismissing = false}) async {
    final index = _courses.indexWhere((course) => course.code == code);
    if (index < 0 || _busyReminders.contains(code)) return false;
    final removed = _courses[index];
    final updated = List.of(_courses)..removeAt(index);
    if (!await _saveCourses(updated, dismissing: dismissing)) return false;

    if (removed.reminderOn) unawaited(_cancelRemovedReminder(code));
    if (mounted && !dismissing) _offerUndo(removed, index);
    return true;
  }

  void _finishDismissal(String code) {
    final index = _courses.indexWhere((course) => course.code == code);
    final removed = _courses[index];
    setState(() {
      _courses = List.of(_courses)..removeAt(index);
      _savingCourses = false;
    });
    _offerUndo(removed, index);
  }

  void _offerUndo(Course course, int index) {
    final code = course.code;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$code removed'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () async {
            if (!mounted || _courses.any((course) => course.code == code)) {
              return;
            }
            final restoreIndex = index.clamp(0, _courses.length);
            final updated = List.of(_courses)
              ..insert(restoreIndex, course.copyWith(reminderOn: false));
            await _saveCourses(updated);
          },
        ),
      ),
    );
  }

  void _showCourseActions(Course course) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.star),
              title: const Text('Toggle favourite'),
              onTap: () {
                Navigator.pop(sheetContext);
                _toggleFavorite(course.code);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              onTap: () async {
                Navigator.pop(sheetContext);
                if (await _confirmRemoval(course) && mounted) {
                  await _removeCourse(course.code);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDuplicateCourse(String code) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$code is already in your courses')));
  }

  Future<void> _clearFavourites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => const ConfirmScreen(message: 'Clear all Favourites?'),
      ),
    );

    if (!mounted || confirmed != true) return;

    await _saveCourses([
      for (final course in _courses) course.copyWith(isFavorite: false),
    ]);
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => const AddCourseDialog(),
    );
    if (!mounted || course == null) return;
    if (_courses.any((row) => row.code == course.code)) {
      _showDuplicateCourse(course.code);
      return;
    }
    final updated = [..._courses, course];
    _sortByDay(updated);
    await _saveCourses(updated);
  }

  Future<void> _openCourse(Course course) async {
    if (!_canChangeCourses || _busyReminders.contains(course.code)) return;
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );
    if (!mounted || result == null) return;
    final index = _courses.indexWhere((row) => row.code == course.code);
    if (index < 0) return;
    if (result == true) {
      await _removeCourse(course.code);
    } else if (result is Course) {
      if (result.code != course.code &&
          _courses.any((row) => row.code == result.code)) {
        _showDuplicateCourse(result.code);
        return;
      }
      final current = _courses[index];
      final keepReminder =
          current.reminderOn &&
          current.code == result.code &&
          current.name == result.name &&
          current.day == result.day &&
          current.time == result.time;
      final updated = List.of(_courses);
      updated[index] = result.copyWith(reminderOn: keepReminder);
      _sortByDay(updated);
      final saved = await _saveCourses(updated);
      if (saved && current.reminderOn && !keepReminder) {
        unawaited(_cancelRemovedReminder(current.code));
      }
    }
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadCourses());
  }

  @override
  Widget build(BuildContext context) {
    final appBar = AppBar(
      title: const Text('My Courses'),
      actions: [
        IconButton(
          icon: const Icon(Icons.clear_all),
          tooltip: 'Clear all Favourites',
          onPressed: _canChangeCourses ? _clearFavourites : null,
        ),
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: _canChangeCourses ? _addCourse : null,
        ),
        IconButton(
          icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list),
          tooltip: 'Grid view',
          onPressed: _canChangeCourses
              ? () => setState(() => _isGrid = !_isGrid)
              : null,
        ),
      ],
    );
    if (_loadingCourses) {
      return Scaffold(
        appBar: appBar,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadFailed) {
      return Scaffold(
        appBar: appBar,
        body: Center(
          child: TextButton(
            onPressed: _loadCourses,
            child: const Text('Could not load courses. Retry'),
          ),
        ),
      );
    }

    final totalCh = _courses.fold(
      0,
      (total, course) => total + course.creditHours,
    );
    return Scaffold(
      appBar: appBar,
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('${_courses.length} courses · $totalCh credit hours'),
            ),
          ),
          Expanded(
            child: _courses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No courses. Add one below.'),
                        FilledButton(
                          onPressed: _canChangeCourses ? _addCourse : null,
                          child: const Text('Add course'),
                        ),
                      ],
                    ),
                  )
                : _isGrid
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
                // Swipe removal is available in the list view.
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _courses.length,
                    buildDefaultDragHandles: false,
                    onReorderItem: _reorderCourses,
                    itemBuilder: (context, index) {
                      final course = _courses[index];
                      return Dismissible(
                        key: ValueKey(course.code),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red.shade400,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (_) async {
                          if (!await _confirmRemoval(course) || !mounted) {
                            return false;
                          }
                          return _removeCourse(course.code, dismissing: true);
                        },
                        onDismissed: (_) => _finishDismissal(course.code),
                        child: ListTile(
                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Icon(
                              course.enrolled ? Icons.check : course.icon,
                              color: course.enrolled
                                  ? Colors.green.shade800
                                  : Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
                            ),
                          ),
                          title: Text(course.code),
                          subtitle: Text(
                            '${course.day.substring(0, 3)} ${course.time}\n ${course.instructor ?? 'TBA'}',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: course.reminderOn
                                    ? 'Cancel reminder'
                                    : 'Set class reminder',
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                ),
                                onPressed:
                                    !_canChangeCourses ||
                                        _busyReminders.contains(course.code)
                                    ? null
                                    : () => _toggleReminder(course.code),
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
                                onPressed: _canChangeCourses
                                    ? () => _toggleFavorite(course.code)
                                    : null,
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                enabled: _canChangeCourses,
                                child: const Tooltip(
                                  message: 'Drag to reorder',
                                  child: Padding(
                                    padding: EdgeInsets.all(8),
                                    child: Icon(Icons.drag_handle),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          onLongPress: () => _showCourseActions(course),
                          onTap: () => _openCourse(course),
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
