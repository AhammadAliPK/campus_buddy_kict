import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart'; // ← NEW this week
import 'package:campus_buddy_kict/add_course_dialog.dart'; // ← NEW
import 'package:campus_buddy_kict/screens/course_detail_screen.dart'; // ← NEW
import 'package:campus_buddy_kict/screens/confirm_screen.dart'; // ← NEW (exercise)
import 'package:campus_buddy_kict/services/reminder_service.dart'; // <- ADD (Week 10)
import 'package:campus_buddy_kict/services/notes_db.dart'; // ← NEW (W11 homework)

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late List<Course> _courses;

  // ← CHANGED (Week 10 exercise): DateTime's own weekday numbers
  // (monday = 1 ... sunday = 7) — same values as before, so the Week 9 sort
  // still works, and _nextOccurrence can compare with now.weekday
  // (← MOVED in Week 11: now Course.weekdays, so the database's first-run
  // seed can sort by day too)
  static const _dayOrder = Course.weekdays;

  @override
  void initState() {
    super.initState();
    // our own copy, safe to change.
    // ← CHANGED (Week 9 exercise): sorted by day ONCE here, not on every
    // build — otherwise the sort would undo every drag-to-reorder
    _courses = List.of(
      sampleCourses,
    )..sort((a, b) => (_dayOrder[a.day] ?? 8).compareTo(_dayOrder[b.day] ?? 8));
    // ← NEW (Week 11 homework 1): the samples above show for a split second
    // (or for good, where there's no SQLite: web, Windows, tests) — then
    // the saved courses replace them
    _loadCourses();
  }

  // ---- ← NEW (Week 11 homework 1 + 2): the courses table ----

  bool _dbReady = false; // false = no database (yet): keep the list in memory

  Future<void> _loadCourses() async {
    try {
      // first run: the table was just created WITH the sample courses in
      // it (see NotesDb._createCourses), so this is never empty by surprise
      final saved = await NotesDb.instance.loadCourses();
      if (!mounted) return;
      setState(() => _courses = saved);
      _dbReady = true;
    } catch (e) {
      debugPrint('CoursesScreen: no database, courses stay in memory — $e');
      return;
    }
    await _restoreReminders(); // homework 2
  }

  // Homework 2: scheduled notifications are kept by the phone, but the
  // flags were lost on restart (Week 10). Now the flags come back from the
  // DB, so set every bell again — schedule() with the same id replaces any
  // copy the phone still has, and moves a passed one to the next class.
  Future<void> _restoreReminders() async {
    for (final c in _courses.where((c) => c.reminderOn)) {
      try {
        await _scheduleReminder(c);
      } catch (e) {
        debugPrint('CoursesScreen: could not restore ${c.code} — $e');
      }
    }
  }

  // one course changed (star, enrolled, bell, edit)
  void _dbSave(Course c) {
    if (!_dbReady) return;
    final position = _courses.indexOf(c);
    if (position == -1) return;
    NotesDb.instance.saveCourse(c, position).catchError((Object e) {
      debugPrint('CoursesScreen: could not save ${c.code} — $e');
    });
  }

  // the list's shape changed (add, remove, undo, reorder)
  void _dbSaveAll() {
    if (!_dbReady) return;
    NotesDb.instance.saveAllCourses(_courses).catchError((Object e) {
      debugPrint('CoursesScreen: could not save the courses — $e');
    });
  }

  bool _isGrid = false; // ← NEW
  String? _dayFilter; // ← NEW (homework 1): null = all days
  bool _favOnly = false; // ← NEW (homework 3): show only starred courses

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
    _dbSave(_courses[index]); // ← NEW (W11 homework 1)
  }

  void _toggleEnrolled(int index) {
    // ← NEW: same shape as the star
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
    _dbSave(_courses[index]); // ← NEW (W11 homework 1)
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(), // ← NEW (exercise)
      ),
    );
    if (course == null) return; // the user cancelled, so do nothing
    setState(() => _courses.add(course));
    _dbSaveAll(); // ← NEW (W11 homework 1)
  }

  // ← NEW (Week 9 exercise): oldIndex/newIndex count rows ON SCREEN, which
  // can be a filtered view (day chip / favourites only). So move the course
  // inside `shown` first, then put it next to the same neighbour in
  // _courses. With no filter on, this is exactly the lab's
  // removeAt(oldIndex) + insert(newIndex, moved).
  void _reorder(List<Course> shown, int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;
    final moved = shown[oldIndex];
    final after = [...shown]
      ..removeAt(oldIndex)
      ..insert(newIndex, moved);
    setState(() {
      _courses.remove(moved);
      if (newIndex + 1 < after.length) {
        // just above the row that is now below it
        _courses.insert(_courses.indexOf(after[newIndex + 1]), moved);
      } else {
        // dropped at the bottom: just below the row above it
        _courses.insert(_courses.indexOf(after[newIndex - 1]) + 1, moved);
      }
    });
    _dbSaveAll(); // ← NEW (W11 homework 1): your order survives a restart
  }

  // <- ADD (Week 10 Step 13, made weekday-correct = in-class exercise).
  // The next real date + time of a weekly class, after [from] (default:
  // now — the tests below pass their own "now"). null = no usable time,
  // e.g. 'TBA' from the Add popup, or an unknown day.
  //
  // Test examples:
  //  1. Monday 09:00, asked Monday 08:00  -> today 09:00
  //  2. Monday 09:00, asked Monday 10:00  -> next Monday 09:00 (+7 days)
  //  3. Tuesday 14:00, asked Friday 12:00 -> next Tuesday 14:00 (+4 days)
  DateTime? _nextOccurrence(String day, String time, [DateTime? from]) {
    // first HH:MM in the text: '14:00–15:30' -> 14 and 00. (The lab's
    // time.split(':') expects just '14:00' and would crash on '00–15'.)
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(time);
    final weekday = _dayOrder[day];
    if (match == null || weekday == null) return null;
    final now = from ?? DateTime.now();
    final daysAhead = (weekday - now.weekday + 7) % 7; // 0 = today
    var when = DateTime(
      now.year,
      now.month,
      now.day + daysAhead, // DateTime rolls day 33 over into next month
      int.parse(match[1]!),
      int.parse(match[2]!),
    );
    if (!when.isAfter(now)) {
      // it's today but already started/passed -> same time next week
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

  static const _remindBefore = Duration(minutes: 15);

  // <- ADD (Week 10 Step 15, as a helper so swipe/remove/edit reuse it).
  // Returns when the reminder will fire, or null if the course has no time.
  Future<DateTime?> _scheduleReminder(Course c) async {
    // the next class that is still MORE than 15 min away, so the reminder
    // is never in the past (the lab's version silently does nothing if the
    // class starts in under 15 minutes — but the bell still turns on)
    final classAt = _nextOccurrence(
      c.day,
      c.time,
      DateTime.now().add(_remindBefore),
    );
    if (classAt == null) return null;
    final when = classAt.subtract(_remindBefore);
    await ReminderService.schedule(
      c.code.hashCode, // stable id per course
      c.code,
      '${c.name} starts in 15 minutes',
      when,
    );
    return when;
  }

  // a removed course must not keep ringing
  void _cancelReminder(Course c) {
    if (c.reminderOn) ReminderService.cancel(c.code.hashCode);
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  // <- ADD (Week 10 Step 15): the bell's onPressed
  Future<void> _toggleReminder(Course course) async {
    try {
      if (course.reminderOn) {
        await ReminderService.cancel(course.code.hashCode);
      } else {
        // ← NEW (homework 2): permission off -> say how to fix it, bell
        // stays off (otherwise it would look on but never ring)
        final problem = await ReminderService.problem();
        if (!mounted) return;
        if (problem != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(problem),
              duration: const Duration(seconds: 8), // long enough to read
            ),
          );
          return;
        }
        final when = await _scheduleReminder(course);
        if (!mounted) return;
        if (when == null) {
          _snack('${course.code} has no class time — tap it and edit the time');
          return; // bell stays off
        }
        const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final hh = when.hour.toString().padLeft(2, '0');
        final mm = when.minute.toString().padLeft(2, '0');
        _snack('Reminder set for ${days[when.weekday - 1]} $hh:$mm');
      }
    } catch (e) {
      if (mounted) _snack('Could not change the reminder: $e');
      return;
    }
    if (!mounted) return;
    // real position, not the lab's _courses[index] (the list is filtered)
    final i = _courses.indexOf(course);
    if (i == -1) return; // removed while we waited
    setState(() {
      _courses[i] = course.copyWith(reminderOn: !course.reminderOn);
    });
    _dbSave(_courses[i]); // ← NEW (W11 homework 2): the bell survives too
  }

  // ← NEW (exercise): works here because this screen owns _courses
  Future<void> _clearFavourites() async {
    final yes = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ConfirmScreen(
          message: 'This removes the star from every course.',
        ),
      ),
    );
    if (yes != true) return; // No, or the back button (null)
    setState(() {
      _courses = [for (final c in _courses) c.copyWith(isFavorite: false)];
    });
    if (_dbReady) {
      // ← NEW (W11 homework 1): one UPDATE for every row
      NotesDb.instance.clearFavourites().catchError((Object e) {
        debugPrint('CoursesScreen: could not clear favourites — $e');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    int totalCh = 0; // ← NEW
    for (final c in _courses) {
      // ← NEW
      totalCh = totalCh + c.creditHours; // ← NEW
    } // ← NEW
    final enrolledCh =
        _courses // ← NEW
            .where((c) => c.enrolled)
            .fold<int>(0, (sum, c) => sum + c.creditHours);
    final shown =
        _courses // ← CHANGED (Week 9 exercise): your own order, not re-sorted
            .where((c) => _dayFilter == null || c.day == _dayFilter)
            .where((c) => !_favOnly || c.isFavorite)
            .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            // ← NEW (exercise)
            icon: const Icon(Icons.star_border),
            tooltip: 'Clear all favourites',
            onPressed: _clearFavourites,
          ),
          IconButton(
            // ← NEW: opens the Add popup
            icon: const Icon(Icons.add),
            onPressed: _addCourse,
          ),
          IconButton(
            icon: _isGrid
                ? const Icon(Icons.grid_on)
                : const Icon(Icons.list), // ← CHANGED
            tooltip: 'Grid view',
            onPressed: () => setState(() => _isGrid = !_isGrid), // ← CHANGED
          ),
        ],
      ),
      body: Column(
        // ← CHANGED
        children: [
          Card(
            // ← NEW
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${_courses.length} courses · $totalCh credit hours\n'
                'Enrolled: $enrolledCh CH', // ← NEW: the second line
              ),
            ),
          ),
          Padding(
            // ← NEW: the filter chips (wrap onto a second line if needed)
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                FilterChip(
                  label: const Text('★ Favourites only'),
                  selected: _favOnly,
                  onSelected: (v) => setState(() => _favOnly = v),
                ),
                for (final d in [null, ..._dayOrder.keys.take(5)])
                  ChoiceChip(
                    label: Text(d == null ? 'All' : d.substring(0, 3)),
                    selected: _dayFilter == d,
                    onSelected: (_) => setState(() => _dayFilter = d),
                  ),
              ],
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Text(
                      _favOnly
                          ? 'No starred courses yet'
                          : 'No classes! Alhamdulillah :)',
                    ),
                  )
                : _isGrid // ← CHANGED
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
                // ← CHANGED (Week 9 exercise): was ListView.builder
                // Exercise answer: yes — on a phone, drag-to-reorder and the
                // Step 6 bottom sheet both start with a long-press on the
                // row, and only one gesture can win; the ListTile's
                // onLongPress wins, so the menu opens and the row never
                // drags (on Windows/web reorder still works via the ≡
                // handles). Swipe-remove does not fight it: a swipe starts
                // moving sideways at once, a reorder only after a hold.
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shown.length, // ← CHANGED
                    onReorderItem: (oldIndex, newIndex) =>
                        _reorder(shown, oldIndex, newIndex),
                    itemBuilder: (context, index) {
                      final course = shown[index]; // ← CHANGED
                      // shown is filtered, so find this course's real
                      // position in _courses before changing it
                      final i = _courses.indexOf(course);
                      // ← NEW (Week 9 Step 2–4). Swipe-to-remove is in the
                      // list view only — Dismissible doesn't work in the grid.
                      return Dismissible(
                        key: ValueKey(course.code), // never the index
                        direction: DismissDirection.endToStart, // right → left
                        background: Container(
                          color: Colors.red.shade400, // revealed behind the row
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (_) async {
                          // Step 3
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
                        onDismissed: (_) {
                          // Step 4. i, not index: index counts rows on
                          // screen, i is the real position in _courses
                          final removed = _courses.removeAt(i); // remember WHAT
                          _cancelReminder(removed); // ← NEW (Week 10)
                          setState(() {});
                          _dbSaveAll(); // ← NEW (W11 homework 1)
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${removed.code} removed'),
                              action: SnackBarAction(
                                label: 'UNDO',
                                // clamp: if more rows were swiped since, i
                                // may be past the end — put it last instead
                                // of crashing
                                onPressed: () {
                                  setState(
                                    () => _courses.insert(
                                      i.clamp(0, _courses.length),
                                      removed,
                                    ),
                                  );
                                  _dbSaveAll(); // ← NEW (W11 homework 1)
                                  // ← NEW (Week 10): bell was on -> set again
                                  if (removed.reminderOn) {
                                    _scheduleReminder(removed);
                                  }
                                },
                              ),
                            ),
                          );
                        },
                        child: ListTile(
                          leading: GestureDetector(
                            // ← CHANGED: row tap now opens details, so
                            // tapping the round icon enrolls instead
                            onTap: () => _toggleEnrolled(i),
                            child: CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              child: Icon(
                                course
                                        .enrolled // ← CHANGED: was course.icon
                                    ? Icons.check_circle
                                    : course.icon,
                                color:
                                    course
                                        .enrolled // ← CHANGED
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
                            '${course.day.substring(0, 3)} ${course.time.split('–').first} · ${course.venue} · ${course.instructor ?? 'TBA'}', // ← CHANGED: instructor moved here
                          ),
                          isThreeLine: true,
                          // <- UPDATE (Week 10 Step 14): two buttons -> a Row
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                // <- ADD: the bell
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                  color: course.reminderOn
                                      ? Theme.of(context).colorScheme.primary
                                      : null,
                                ),
                                tooltip: 'Remind me 15 min before',
                                onPressed: () => _toggleReminder(course),
                              ),
                              IconButton(
                                // ← CHANGED: was Text(course.instructor ?? 'TBA')
                                icon: Icon(
                                  course.isFavorite
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: course.isFavorite
                                      ? Colors.amber
                                      : null,
                                ),
                                onPressed: () => _toggleFavorite(i),
                              ),
                            ],
                          ),
                          onTap: () async {
                            // ← CHANGED: opens the detail page
                            // the answer is true (removed), an edited Course
                            // (homework 2), or null (back button)
                            final answer = await Navigator.push<Object>(
                              context,
                              MaterialPageRoute(
                                // course, not _courses[index]: the list is
                                // sorted + filtered, so index != position in _courses
                                builder: (_) =>
                                    CourseDetailScreen(course: course),
                              ),
                            );
                            if (answer == true) {
                              _cancelReminder(course); // ← NEW (Week 10)
                              setState(() => _courses.remove(course));
                              _dbSaveAll(); // ← NEW (W11 homework 1)
                            } else if (answer is Course) {
                              // ← NEW (homework 2): replace that row
                              setState(() {
                                _courses[_courses.indexOf(course)] = answer;
                              });
                              _dbSave(answer); // ← NEW (W11 homework 1)
                              // ← NEW (Week 10): day/time may have changed,
                              // so move the reminder (same id replaces it)
                              if (answer.reminderOn &&
                                  await _scheduleReminder(answer) == null) {
                                // the new time isn't usable -> bell off
                                await ReminderService.cancel(
                                  answer.code.hashCode,
                                );
                                final j = _courses.indexOf(answer);
                                if (mounted && j != -1) {
                                  setState(() {
                                    _courses[j] = answer.copyWith(
                                      reminderOn: false,
                                    );
                                  });
                                  _dbSave(_courses[j]); // ← NEW (W11 HW)
                                }
                              }
                            }
                          },
                          // ← CHANGED (Week 9 Step 6): was the "Are you
                          // sure?" dialog — now a menu that slides up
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
                                      _toggleFavorite(i);
                                      Navigator.pop(context); // close the menu
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.delete),
                                    title: const Text('Remove'),
                                    onTap: () {
                                      _cancelReminder(
                                        course,
                                      ); // ← NEW (Week 10)
                                      setState(() => _courses.remove(course));
                                      _dbSaveAll(); // ← NEW (W11 homework 1)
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
