import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show DateTimeComponents;
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false; // the screen remembers which view is on
  bool _favOnly = false; // Homework 3: is the "favourites only" chip on?
  String? _dayFilter; // Week 4 day filter, picked with chips; null = All days
  List<Course> _courses = []; // filled from the database, see _loadCourses
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  /// Week 11 homework 1 + 2 — read the courses back, then restore the bells.
  Future<void> _loadCourses() async {
    var courses = await NotesDb.instance.loadCourses();
    if (courses.isEmpty) {
      // First run: start from my timetable (day, then time). After that the
      // order the user drags into sticks (Week 9 exercise).
      courses = sortedByDay(sampleCourses);
      await NotesDb.instance.saveCourses(courses);
    }
    if (!mounted) return;
    setState(() {
      _courses = courses;
      _loading = false;
    });
    // The bells are saved now, so make the phone match them: bell on =
    // schedule again (same ids, so it replaces and never doubles), bell off
    // = cancel anything left over from before.
    await ReminderService.init(); // the time zone must be ready first
    for (final c in courses) {
      c.reminderOn ? await _scheduleReminders(c) : await _cancelReminders(c);
    }
  }

  /// Week 11 — change the list on screen AND in the database. Every edit to
  /// _courses goes through here, so nothing is forgotten after a restart.
  void _update(VoidCallback change) {
    setState(change);
    NotesDb.instance.saveCourses(_courses);
  }

  /// Week 10 Step 13 + in-class exercise — weekday-correct next occurrence.
  /// [time] may be a range like '14:00–15:20'; only the start counts.
  /// The class on [day] at that time: today if it is still ahead,
  /// otherwise later this week, otherwise the same day next week.
  ///   Monday 09:00, asked Monday 08:00    -> today 09:00
  ///   Monday 09:00, asked Monday 10:00    -> next Monday 09:00
  ///   Thursday 14:00, asked Tuesday 16:00 -> this Thursday 14:00
  DateTime _nextOccurrence(String day, String time) {
    final parts = time.split(RegExp('[–-]')).first.trim().split(':');
    final now = DateTime.now();
    var when = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    final weekday = dayOrder[day]!; // Monday = 1 ... Sunday = 7, like DateTime
    // % 7 keeps it 0..6: how many days forward to reach that weekday
    when = when.add(Duration(days: (weekday - when.weekday) % 7));
    if (!when.isAfter(now)) when = when.add(const Duration(days: 7));
    return when;
  }

  /// Does [time] start with an HH:MM time? ('TBA' does not.)
  bool _hasTime(String time) => RegExp(r'^\s*\d{1,2}:\d{2}').hasMatch(time);

  /// One weekly reminder per class day, 15 minutes before class.
  /// (The lab schedules a single one-off; repeating weekly means the bell
  /// keeps working after the first class.)
  Future<void> _scheduleReminders(Course c) async {
    if (!_hasTime(c.time)) return;
    for (final day in c.days) {
      final when = _nextOccurrence(
        day,
        c.time,
      ).subtract(const Duration(minutes: 15));
      await ReminderService.schedule(
        ReminderService.idFor(c.code, dayOrder[day]!), // stable id per class
        c.code,
        '${c.name} starts in 15 minutes · ${c.venue}',
        when,
        repeat: DateTimeComponents.dayOfWeekAndTime, // every week
        payload: 'courses',
      );
    }
  }

  /// Cancels every weekday's id, so a day removed in Edit is cleared too.
  Future<void> _cancelReminders(Course c) async {
    for (var weekday = 1; weekday <= 7; weekday++) {
      await ReminderService.cancel(ReminderService.idFor(c.code, weekday));
    }
  }

  /// Week 10 Step 15 — the bell. Reminder on? Cancel it.
  /// Otherwise schedule it 15 minutes before each class.
  Future<void> _toggleReminder(int index) async {
    final course = _courses[index];
    final messenger = ScaffoldMessenger.of(context);
    if (course.reminderOn) {
      await _cancelReminders(course);
    } else {
      // Assignment 8 HW2 — never fail silently when notifications are off.
      if (!await ReminderService.isAllowed()) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Notifications are off. Turn them on in '
                '${ReminderService.settingsPath}',
              ),
            ),
          );
        return;
      }
      if (!_hasTime(course.time)) {
        messenger.showSnackBar(
          SnackBar(content: Text('${course.code} has no class time yet')),
        );
        return;
      }
      await _scheduleReminders(course);
    }
    if (!mounted) return;
    _update(
      () => _courses[index] = course.copyWith(reminderOn: !course.reminderOn),
    );
  }

  void _toggleFavorite(int index) {
    _update(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  // Week 10 — the enrolment toggle is back: tap the round icon on a row.
  void _toggleEnrolled(int index) {
    _update(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );
    if (course == null) return; // the user cancelled, so do nothing
    _update(() => _courses.add(course));
  }

  // Week 6 exercise: this one works, because _courses lives in this State
  Future<void> _clearFavourites() async {
    final yes = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const ConfirmScreen(message: 'Remove the star from every course?'),
      ),
    );
    if (yes != true) return; // No, or system back (null) = do nothing
    _update(() {
      _courses = _courses.map((c) => c.copyWith(isFavorite: false)).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    double totalCh = 0;
    for (final c in _courses) {
      totalCh = totalCh + c.creditHours;
    }
    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<double>(0, (sum, c) => sum + c.creditHours);

    // Week 4 day filter, now picked with chips and reading from _courses.
    // A Tue/Thu course shows under both Tue and Thu.
    // Homework 3: when the chip is on, also keep only starred courses.
    // Week 9: no more sortedByDay here — the list keeps the user's drag order
    // (it still starts sorted, see initState).
    final shown = _courses
        .where((c) => _dayFilter == null || c.days.contains(_dayFilter))
        .where((c) => !_favOnly || c.isFavorite)
        .toList();
    // Reordering only makes sense on the full list: with a filter on, the
    // row numbers on screen are not the positions in _courses.
    final canReorder = _dayFilter == null && !_favOnly;
    final gridCourses = sortedByDay(_courses);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _addCourse),
          IconButton(
            icon: const Icon(Icons.star_outline),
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
                '${_courses.length} courses · ${formatCh(totalCh)} credit hours\n'
                'Enrolled: ${formatCh(enrolledCh)} CH',
              ),
            ),
          ),
          // Day chips (Week 4 filter) + Homework 3 favourites chip.
          // The list view uses them; the grid always shows everything.
          if (!_isGrid)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              // Wrap = a Row that moves to a new line when it runs out of
              // width, so every chip stays visible on small phones.
              child: Wrap(
                spacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _dayFilter == null,
                    onSelected: (_) => setState(() => _dayFilter = null),
                  ),
                  for (final d in weekdays)
                    ChoiceChip(
                      label: Text(d.substring(0, 3)),
                      selected: _dayFilter == d,
                      onSelected: (_) => setState(() => _dayFilter = d),
                    ),
                  FilterChip(
                    label: const Text('★ favourites only'),
                    selected: _favOnly,
                    onSelected: (v) => setState(() => _favOnly = v),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _courses.isEmpty
                // Assignment 7 HW2 — everything removed: offer the add popup.
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No courses — add one below'),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _addCourse,
                          icon: const Icon(Icons.add),
                          label: const Text('Add course'),
                        ),
                      ],
                    ),
                  )
                : _isGrid
                // Swipe-remove lives in the list view only — Dismissible does
                // not really work in a grid.
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, // two cards per row
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemCount: gridCourses.length,
                    itemBuilder: (context, index) {
                      final course = gridCourses[index];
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
                : shown.isEmpty
                ? Center(
                    child: Text(
                      _favOnly
                          ? 'No starred courses here — tap a ☆ first'
                          : 'No classes! Alhamdulillah :)',
                    ),
                  )
                // Week 9 exercise — ListView.builder -> ReorderableListView.builder
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shown.length,
                    buildDefaultDragHandles: canReorder,
                    // onReorderItem (newer Flutter) already hands us the
                    // fixed newIndex, so the old onReorder line
                    // `if (newIndex > oldIndex) newIndex--;` is not needed.
                    onReorderItem: (oldIndex, newIndex) {
                      _update(() {
                        final moved = _courses.removeAt(oldIndex);
                        _courses.insert(newIndex, moved);
                      });
                    },
                    // Q: Does drag-to-reorder conflict with the long-press
                    // bottom sheet? Yes — both listen for a long-press on the
                    // same row, and the gesture arena lets only one of them
                    // win, so the row either opens the menu or starts the
                    // drag, never both. Swipe-remove mostly gets along with
                    // reordering: a quick sideways swipe is won by the
                    // Dismissible before the long-press timer runs out.
                    itemBuilder: (context, index) {
                      final course = shown[index];
                      // `index` counts rows in the FILTERED list.
                      // The toggles must change the course in _courses,
                      // so find where this course sits in the full list.
                      final realIndex = _courses.indexOf(course);
                      // Week 9 Steps 2–4 — swipe left to remove, with undo.
                      return Dismissible(
                        // key by the course code, never by index (indexes
                        // shift when rows go). ReorderableListView needs it too.
                        key: ValueKey(course.code),
                        direction: DismissDirection.endToStart, // right -> left
                        background: Container(
                          color: Colors.red.shade400, // revealed behind the row
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        // Step 3 — ask first, but only for an enrolled course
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
                              false; // tapped outside the dialog -> "Keep"
                        },
                        // Step 4 — remove it, remember WHAT was removed, offer UNDO
                        onDismissed: (_) {
                          final removed = _courses[realIndex];
                          _update(() => _courses.removeAt(realIndex));
                          _cancelReminders(removed); // gone -> no reminders
                          // hide the old snack bar first, so the UNDO on
                          // screen always belongs to the LAST swipe
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text('${removed.code} removed'),
                                action: SnackBarAction(
                                  label: 'UNDO',
                                  // clamp: if more rows went since, put it back
                                  // at the end instead of crashing
                                  onPressed: () {
                                    _update(
                                      () => _courses.insert(
                                        realIndex.clamp(0, _courses.length),
                                        removed,
                                      ),
                                    );
                                    // back -> its bell's reminders come back
                                    if (removed.reminderOn) {
                                      _scheduleReminders(removed);
                                    }
                                  },
                                ),
                              ),
                            );
                        },
                        child: ListTile(
                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,
                          // Week 10 — tap the round icon to enrol / unenrol.
                          // InkWell (not GestureDetector) so it ripples.
                          leading: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _toggleEnrolled(realIndex),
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
                          // Week 4 homework: 'Mon 09:00–10:30 · LT A', and
                          // ?? shows 'TBA' when the instructor is missing
                          subtitle: Text(
                            '${course.name}\n'
                            '${course.shortDays} ${course.time} · ${course.venue}'
                            ' · ${course.instructor ?? 'TBA'}',
                          ),
                          isThreeLine: true,
                          // Week 10 Step 14 — bell + star, side by side
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                ),
                                tooltip: 'Remind me 15 min before class',
                                onPressed: () => _toggleReminder(realIndex),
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
                                onPressed: () => _toggleFavorite(realIndex),
                              ),
                            ],
                          ),
                          onTap: () async {
                            final result = await Navigator.push(
                              // ← drop the <bool>: could be bool OR Course
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    CourseDetailScreen(course: course),
                              ),
                            );
                            if (result == true) {
                              _update(() => _courses.remove(course)); // removed
                              _cancelReminders(course);
                            } else if (result is Course) {
                              // code is UNIQUE in the database, so an edit
                              // may not reuse another course's code
                              if (_courses.any(
                                (c) => c != course && c.code == result.code,
                              )) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${result.code} is already in your list',
                                    ),
                                  ),
                                );
                                return;
                              }
                              _update(() {
                                final i = _courses.indexOf(course);
                                _courses[i] = result; // edited → swap the row
                              });
                              // the time or days may have changed:
                              // clear the old reminders, set the new ones
                              await _cancelReminders(course);
                              if (result.reminderOn) {
                                _scheduleReminders(result);
                              }
                            }
                          },
                          // Week 9 Step 6 — long-press opens a menu from the bottom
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
                                      _toggleFavorite(realIndex);
                                      Navigator.pop(context); // close the menu
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.delete),
                                    title: const Text('Remove'),
                                    onTap: () {
                                      final removed = _courses[realIndex];
                                      _update(
                                        () => _courses.removeAt(realIndex),
                                      );
                                      _cancelReminders(removed);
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
                  ),
          ),
        ],
      ),
    );
  }
}
