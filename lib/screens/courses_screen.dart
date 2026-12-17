import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/screens/clear_favourites_screen.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/services/reminder_preferences.dart';
import 'package:campus_buddy_kict/services/reminder_schedule.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({
    super.key,
    this.reminders,
    this.reminderPreferences,
    this.now,
  });

  /// Injectable notification scheduler (defaults to [ReminderService.instance]).
  final ReminderScheduler? reminders;

  /// Injectable persistence for enabled reminder codes.
  final ReminderPreferences? reminderPreferences;

  /// Injectable clock used for reminder scheduling tests.
  final DateTime Function()? now;

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late final ReminderScheduler _reminders;
  late final ReminderPreferences _reminderPreferences;
  late final DateTime Function() _now;

  late List<Course> _courses;

  final Set<String> _enabledReminderCodes = {};
  final Set<String> _busyReminderCodes = {};

  bool _isGrid = false;
  bool _reorderMode = false;

  String? _dayFilter;
  bool _favouritesOnly = false;

  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

  @override
  void initState() {
    super.initState();
    _reminders = widget.reminders ?? ReminderService.instance;
    _reminderPreferences =
        widget.reminderPreferences ?? SharedPreferencesReminderPreferences();
    _now = widget.now ?? DateTime.now;
    _courses = List.of(sampleCourses); // our own copy, safe to change
    _restoreReminders();
  }

  String _codeKey(String code) => normalizeReminderCode(code);

  int _indexForKey(String key) =>
      _courses.indexWhere((course) => _codeKey(course.code) == key);

  Course? _courseForKey(String key) {
    final index = _indexForKey(key);
    return index == -1 ? null : _courses[index];
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _persistReminders() async {
    try {
      await _reminderPreferences.saveEnabledCodes(
        Set<String>.of(_enabledReminderCodes),
      );
      return true;
    } catch (_) {
      // The reminder still works for this session; the caller warns the user.
      return false;
    }
  }

  Future<void> _scheduleReminder(Course course, ReminderOccurrence occurrence) {
    return _reminders.schedule(
      id: reminderNotificationId(course.code),
      title: '${course.code} starts soon',
      body:
          '${course.name} starts in 15 minutes at ${course.time} '
          '(${course.venue}).',
      scheduledAt: occurrence.reminderAt,
    );
  }

  Future<void> _restoreReminders() async {
    Set<String> stored;
    try {
      stored = await _reminderPreferences.loadEnabledCodes();
    } catch (_) {
      // Widget tests (and a broken preferences store) fall back to no reminders.
      return;
    }
    if (!mounted) {
      return;
    }

    final validKeys = <String>{};
    for (final course in _courses) {
      if (parseCourseStartTime(course.time) != null &&
          parseCourseWeekday(course.day) != null) {
        validKeys.add(_codeKey(course.code));
      }
    }

    final restored = <String>{};
    final stale = <String>[];
    for (final raw in stored) {
      final key = _codeKey(raw);
      if (validKeys.contains(key)) {
        restored.add(key);
      } else if (!_enabledReminderCodes.contains(key)) {
        stale.add(raw);
      }
    }
    for (final raw in stale) {
      try {
        await _reminders.cancel(reminderNotificationId(raw));
      } catch (_) {
        // Best effort cleanup; stale entries are dropped from preferences too.
      }
    }
    if (!mounted) {
      return;
    }

    setState(() {
      _enabledReminderCodes.addAll(restored);
      for (var i = 0; i < _courses.length; i++) {
        final key = _codeKey(_courses[i].code);
        if (restored.contains(key) && !_courses[i].reminderOn) {
          _courses[i] = _courses[i].copyWith(reminderOn: true);
        }
      }
    });

    final storedKeys = stored.map(_codeKey).toSet();
    final current = _enabledReminderCodes;
    if (current.length != storedKeys.length ||
        !current.containsAll(storedKeys)) {
      await _persistReminders();
    }
  }

  Future<void> _toggleReminder(Course course) async {
    final key = _codeKey(course.code);
    if (_busyReminderCodes.contains(key)) {
      return;
    }

    if (course.reminderOn) {
      setState(() => _busyReminderCodes.add(key));
      try {
        await _reminders.cancel(reminderNotificationId(course.code));
      } catch (_) {
        if (!mounted) {
          return;
        }
        setState(() => _busyReminderCodes.remove(key));
        _showMessage('Could not turn off reminder for ${course.code}.');
        return;
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _busyReminderCodes.remove(key);
        _enabledReminderCodes.remove(key);
        final index = _indexForKey(key);
        if (index != -1) {
          _courses[index] = _courses[index].copyWith(reminderOn: false);
        }
      });
      final saved = await _persistReminders();
      if (!mounted) {
        return;
      }
      const base = 'Reminder turned off for';
      _showMessage(
        saved
            ? '$base ${course.code}.'
            : '$base ${course.code}. The reminder setting could not be saved.',
      );
      return;
    }

    final initialOccurrence = reminderOccurrenceFor(
      day: course.day,
      time: course.time,
      now: _now(),
    );
    if (initialOccurrence == null) {
      _showMessage(
        'Add a valid start time (e.g. 09:00–10:30) to set a reminder for '
        '${course.code}.',
      );
      return;
    }

    setState(() => _busyReminderCodes.add(key));
    bool granted;
    try {
      granted = await _reminders.requestPermission();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _busyReminderCodes.remove(key));
      _showMessage('Could not set reminder for ${course.code}.');
      return;
    }
    if (!mounted) {
      return;
    }
    if (!granted) {
      setState(() => _busyReminderCodes.remove(key));
      _showMessage(
        'Notification permission was denied, so no reminder was set for '
        '${course.code}.',
      );
      return;
    }

    final latest = _courseForKey(key);
    if (latest == null) {
      setState(() => _busyReminderCodes.remove(key));
      return;
    }
    final occurrence = reminderOccurrenceFor(
      day: latest.day,
      time: latest.time,
      now: _now(),
    );
    if (occurrence == null) {
      setState(() => _busyReminderCodes.remove(key));
      _showMessage(
        'Add a valid start time (e.g. 09:00–10:30) to set a reminder for '
        '${latest.code}.',
      );
      return;
    }

    try {
      await _scheduleReminder(latest, occurrence);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _busyReminderCodes.remove(key));
      _showMessage('Could not set reminder for ${latest.code}.');
      return;
    }
    if (!mounted) {
      return;
    }
    final index = _indexForKey(key);
    if (index == -1) {
      try {
        await _reminders.cancel(reminderNotificationId(latest.code));
      } catch (_) {}
      if (mounted) {
        setState(() => _busyReminderCodes.remove(key));
      }
      return;
    }
    setState(() {
      _busyReminderCodes.remove(key);
      _enabledReminderCodes.add(key);
      _courses[index] = _courses[index].copyWith(reminderOn: true);
    });
    final saved = await _persistReminders();
    if (!mounted) {
      return;
    }
    final String message;
    if (occurrence.startsSoon) {
      message =
          '${latest.code} starts within 15 minutes. Reminder set for next week.';
    } else if (occurrence.rolledToNextWeek) {
      message = 'Reminder set for ${latest.code}. Next reminder is next week.';
    } else {
      message = 'Reminder set for ${latest.code}.';
    }
    _showMessage(
      saved ? message : '$message The reminder setting could not be saved.',
    );
  }

  List<Course> get _visibleCourses {
    return _courses.where((c) {
      final matchesDay = _dayFilter == null || c.day == _dayFilter;
      final matchesFavourite = !_favouritesOnly || c.isFavorite;
      return matchesDay && matchesFavourite;
    }).toList();
  }

  void _toggleFavorite(Course course) {
    final index = _courses.indexOf(course);
    if (index == -1) {
      return;
    }
    setState(() {
      _courses[index] = course.copyWith(isFavorite: !course.isFavorite);
    });
  }

  void _toggleEnrolled(Course course) {
    final index = _courses.indexOf(course);
    if (index == -1) {
      return;
    }
    setState(() {
      _courses[index] = course.copyWith(enrolled: !course.enrolled);
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );
    if (course == null) {
      return;
    }
    setState(() => _courses.add(course));
  }

  Future<void> _openDetail(Course course) async {
    final result = await Navigator.push<CourseDetailResult>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );
    if (!mounted || result == null) {
      return;
    }
    if (result.removed) {
      await _removeCourse(course);
      return;
    }
    final edited = result.course;
    if (edited != null) {
      await _applyEditedCourse(course, edited);
    }
  }

  Future<void> _applyEditedCourse(Course original, Course edited) async {
    final originalKey = _codeKey(original.code);
    final editedKey = _codeKey(edited.code);
    final index = _indexForKey(originalKey);
    if (index == -1) {
      return;
    }
    final wasOn =
        original.reminderOn || _enabledReminderCodes.contains(originalKey);

    if (!wasOn) {
      setState(() {
        _courses[index] = edited.copyWith(reminderOn: false);
      });
      return;
    }

    setState(() {
      _busyReminderCodes.add(editedKey);
      if (originalKey != editedKey) {
        _busyReminderCodes.add(originalKey);
      }
    });

    try {
      await _reminders.cancel(reminderNotificationId(original.code));
    } catch (_) {
      // Best effort: scheduling the new occurrence below still replaces the id
      // when the course code did not change.
    }

    final occurrence = reminderOccurrenceFor(
      day: edited.day,
      time: edited.time,
      now: _now(),
    );
    if (occurrence == null) {
      _enabledReminderCodes.removeWhere(
        (key) => key == originalKey || key == editedKey,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _busyReminderCodes.remove(editedKey);
        _busyReminderCodes.remove(originalKey);
        final idx = _indexForKey(originalKey);
        if (idx != -1) {
          _courses[idx] = edited.copyWith(reminderOn: false);
        }
      });
      final saved = await _persistReminders();
      if (!mounted) {
        return;
      }
      final base =
          'Reminder turned off for ${edited.code}: add a valid start time to '
          'use reminders.';
      _showMessage(
        saved ? base : '$base The reminder setting could not be saved.',
      );
      return;
    }

    try {
      await _scheduleReminder(edited, occurrence);
    } catch (_) {
      _enabledReminderCodes.removeWhere(
        (key) => key == originalKey || key == editedKey,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _busyReminderCodes.remove(editedKey);
        _busyReminderCodes.remove(originalKey);
        final idx = _indexForKey(originalKey);
        if (idx != -1) {
          _courses[idx] = edited.copyWith(reminderOn: false);
        }
      });
      final saved = await _persistReminders();
      if (!mounted) {
        return;
      }
      final base = 'Could not update reminder for ${edited.code}.';
      _showMessage(
        saved ? base : '$base The reminder setting could not be saved.',
      );
      return;
    }

    _enabledReminderCodes.remove(originalKey);
    _enabledReminderCodes.add(editedKey);
    if (!mounted) {
      return;
    }
    setState(() {
      _busyReminderCodes.remove(editedKey);
      _busyReminderCodes.remove(originalKey);
      final idx = _indexForKey(originalKey);
      if (idx != -1) {
        _courses[idx] = edited.copyWith(reminderOn: true);
      }
    });
    final saved = await _persistReminders();
    if (!mounted) {
      return;
    }
    final String message;
    if (occurrence.startsSoon) {
      message =
          '${edited.code} starts within 15 minutes. Reminder set for next week.';
    } else if (occurrence.rolledToNextWeek) {
      message =
          'Reminder updated for ${edited.code}. Next reminder is next week.';
    } else {
      message = 'Reminder updated for ${edited.code}.';
    }
    _showMessage(
      saved ? message : '$message The reminder setting could not be saved.',
    );
  }

  Future<void> _removeCourse(Course course) async {
    final index = _indexForKey(_codeKey(course.code));
    if (index == -1) {
      return;
    }
    final key = _codeKey(course.code);
    final removed = _courses.removeAt(index);
    setState(() {});
    final hadReminder =
        removed.reminderOn || _enabledReminderCodes.contains(key);
    var saved = true;
    if (hadReminder) {
      try {
        await _reminders.cancel(reminderNotificationId(removed.code));
      } catch (_) {
        // The course is still removed; startup cleanup cancels stale reminders.
      }
      _enabledReminderCodes.remove(key);
      saved = await _persistReminders();
    }
    if (!mounted) {
      return;
    }
    final warning = saved ? '' : ' The reminder setting could not be saved.';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${removed.code} removed$warning'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () => _restoreCourse(removed, index, hadReminder),
          ),
        ),
      );
  }

  Future<void> _restoreCourse(
    Course removed,
    int index,
    bool hadReminder,
  ) async {
    final key = _codeKey(removed.code);
    final restoreAt = index > _courses.length ? _courses.length : index;

    if (!hadReminder) {
      if (!mounted) {
        return;
      }
      setState(() {
        _courses.insert(restoreAt, removed.copyWith(reminderOn: false));
      });
      return;
    }

    final occurrence = reminderOccurrenceFor(
      day: removed.day,
      time: removed.time,
      now: _now(),
    );
    if (occurrence == null) {
      if (!mounted) {
        return;
      }
      setState(() {
        _courses.insert(restoreAt, removed.copyWith(reminderOn: false));
      });
      _showMessage(
        '${removed.code} restored, but its reminder needs a valid start time.',
      );
      return;
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _busyReminderCodes.add(key);
      _courses.insert(restoreAt, removed.copyWith(reminderOn: true));
    });

    try {
      await _scheduleReminder(removed, occurrence);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busyReminderCodes.remove(key);
        _enabledReminderCodes.remove(key);
        final idx = _indexForKey(key);
        if (idx != -1) {
          _courses[idx] = _courses[idx].copyWith(reminderOn: false);
        }
      });
      final saved = await _persistReminders();
      if (!mounted) {
        return;
      }
      final base = 'Could not restore reminder for ${removed.code}.';
      _showMessage(
        saved ? base : '$base The reminder setting could not be saved.',
      );
      return;
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _busyReminderCodes.remove(key);
      _enabledReminderCodes.add(key);
    });
    final saved = await _persistReminders();
    if (!mounted) {
      return;
    }
    final base = occurrence.startsSoon
        ? '${removed.code} restored. It starts within 15 minutes, so its '
              'reminder is set for next week.'
        : '${removed.code} restored and its reminder is back on.';
    _showMessage(
      saved ? base : '$base The reminder setting could not be saved.',
    );
  }

  void _showCourseMenu(Course course) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(course.isFavorite ? Icons.star : Icons.star_border),
              title: Text(
                course.isFavorite
                    ? 'Remove from favourites'
                    : 'Add to favourites',
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _toggleFavorite(course);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              onTap: () {
                Navigator.pop(sheetContext);
                _removeCourse(course);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _clearFavourites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ClearFavouritesScreen()),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() {
      _courses = _courses
          .map((c) => c.isFavorite ? c.copyWith(isFavorite: false) : c)
          .toList();
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('All favourites cleared')));
  }

  void _toggleReorder() {
    setState(() {
      _reorderMode = !_reorderMode;
      if (_reorderMode) {
        // Reordering only makes sense on the full, unfiltered list.
        _isGrid = false;
        _dayFilter = null;
        _favouritesOnly = false;
      }
    });
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      final moved = _courses.removeAt(oldIndex);
      _courses.insert(newIndex, moved);
    });
  }

  void _sortByDay() {
    const order = {
      'Monday': 1,
      'Tuesday': 2,
      'Wednesday': 3,
      'Thursday': 4,
      'Friday': 5,
      'Saturday': 6,
      'Sunday': 7,
    };
    setState(() {
      _courses.sort(
        (a, b) => (order[a.day] ?? 99).compareTo(order[b.day] ?? 99),
      );
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Sorted by day')));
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
    final visible = _visibleCourses;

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
            icon: Icon(_reorderMode ? Icons.check : Icons.swap_vert),
            tooltip: _reorderMode ? 'Finish reordering' : 'Reorder mode',
            onPressed: _toggleReorder,
          ),
          IconButton(
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list),
            tooltip: _isGrid ? 'List view' : 'Grid view',
            onPressed: () => setState(() {
              _isGrid = !_isGrid;
              if (_isGrid) {
                _reorderMode = false;
              }
            }),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'clear-favourites') {
                _clearFavourites();
              } else if (value == 'sort-by-day') {
                _sortByDay();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'sort-by-day',
                child: ListTile(
                  leading: Icon(Icons.sort),
                  title: Text('Sort by day'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'clear-favourites',
                child: ListTile(
                  leading: Icon(Icons.star_outline),
                  title: Text('Clear all favourites'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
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
          if (_reorderMode)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Reorder mode: long-press a row and drag it up or down.',
                textAlign: TextAlign.center,
              ),
            )
          else
            _buildFilterBar(),
          Expanded(
            child: _courses.isEmpty
                ? _buildEmptyState()
                : visible.isEmpty
                ? _buildNoMatches()
                : _buildContent(visible),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          FilterChip(
            label: const Text('★ Favourites only'),
            selected: _favouritesOnly,
            onSelected: (selected) =>
                setState(() => _favouritesOnly = selected),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('All days'),
            selected: _dayFilter == null,
            onSelected: (_) => setState(() => _dayFilter = null),
          ),
          for (final day in _days) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text(day),
              selected: _dayFilter == day,
              onSelected: (_) => setState(() => _dayFilter = day),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContent(List<Course> visible) {
    if (_reorderMode) {
      return ReorderableListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: visible.length,
        onReorderItem: _onReorder,
        itemBuilder: (context, index) {
          final course = visible[index];
          return ListTile(
            key: ValueKey(course.code),
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                course.enrolled ? Icons.check_circle : course.icon,
                color: course.enrolled
                    ? Colors.green
                    : Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            title: Text(course.code),
            subtitle: Text('${course.name} · ${course.day}'),
            trailing: const Icon(Icons.drag_handle),
          );
        },
      );
    }
    if (_isGrid) {
      return GridView.builder(
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.1,
        ),
        itemCount: visible.length,
        itemBuilder: (context, index) {
          final course = visible[index];
          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openDetail(course),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(course.icon, size: 40),
                    const SizedBox(height: 8),
                    Text(
                      course.code,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      course.name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      course.day,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: visible.length,
      itemBuilder: (context, index) => _buildListRow(visible[index], index),
    );
  }

  Widget _buildListRow(Course course, int index) {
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
      },
      onDismissed: (_) {
        _removeCourse(course);
      },
      child: ListTile(
        tileColor: index.isOdd ? Colors.black.withValues(alpha: 0.03) : null,
        leading: Tooltip(
          message: course.enrolled
              ? 'Enrolled — tap to unenroll'
              : 'Tap to mark enrolled',
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _toggleEnrolled(course),
            child: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                course.enrolled ? Icons.check_circle : course.icon,
                color: course.enrolled
                    ? Colors.green
                    : Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ),
        title: Text(course.code),
        subtitle: Text(
          '${course.name} · ${course.day}\n'
          '${course.time} · ${course.venue} · '
          '${course.instructor ?? 'TBA'}',
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_busyReminderCodes.contains(_codeKey(course.code)))
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              IconButton(
                icon: Icon(
                  course.reminderOn
                      ? Icons.notifications_active
                      : Icons.notifications_none,
                  color: course.reminderOn
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                tooltip: course.reminderOn
                    ? 'Turn off class reminder'
                    : 'Set class reminder',
                onPressed: () => _toggleReminder(course),
              ),
            IconButton(
              icon: Icon(
                course.isFavorite ? Icons.star : Icons.star_border,
                color: course.isFavorite ? Colors.amber : null,
              ),
              tooltip: course.isFavorite
                  ? 'Remove from favourites'
                  : 'Add to favourites',
              onPressed: () => _toggleFavorite(course),
            ),
          ],
        ),
        onTap: () => _openDetail(course),
        onLongPress: () => _showCourseMenu(course),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.menu_book_outlined, size: 64),
            const SizedBox(height: 12),
            const Text(
              'No courses — add one below.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _addCourse,
              icon: const Icon(Icons.add),
              label: const Text('Add a course'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoMatches() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.filter_alt_off, size: 64),
            const SizedBox(height: 12),
            const Text('No courses match this filter.'),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => setState(() {
                _dayFilter = null;
                _favouritesOnly = false;
              }),
              child: const Text('Clear filters'),
            ),
          ],
        ),
      ),
    );
  }
}
