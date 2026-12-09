import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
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
  late List<Course> _courses;

  @override
  void initState() {
    super.initState();
    // Our own copy, safe to change. It starts in timetable order (day, then
    // time); after that the order the user drags into sticks (Week 9 exercise).
    _courses = sortedByDay(sampleCourses);
    _syncReminders(); // Week 10 — CSCI 4311 starts enrolled, so remind me
  }

  // Week 10 — one rule: there is a reminder for every class of every
  // ENROLLED course. Call this after anything that changes the list.
  void _syncReminders() => ReminderService.syncCourses(_courses);

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  // Week 10 — the enrolment toggle is back: tap the round icon on a row.
  // Enrolling turns that course's class reminders on; unenrolling, off.
  void _toggleEnrolled(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
    _syncReminders();
    final c = _courses[index];
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            c.enrolled
                ? '${c.code} enrolled · reminder '
                      '${ReminderService.minutesBefore} min before each class'
                : '${c.code} unenrolled · reminders off',
          ),
        ),
      );
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );
    if (course == null) return; // the user cancelled, so do nothing
    setState(() => _courses.add(course));
    _syncReminders();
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
    setState(() {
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
            child: _courses.isEmpty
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
                      setState(() {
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
                          final removed = _courses.removeAt(realIndex);
                          setState(() {});
                          _syncReminders(); // removed -> its reminders go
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
                                    setState(
                                      () => _courses.insert(
                                        realIndex.clamp(0, _courses.length),
                                        removed,
                                      ),
                                    );
                                    _syncReminders(); // back -> reminders too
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
                          trailing: IconButton(
                            icon: Icon(
                              course.isFavorite
                                  ? Icons.star
                                  : Icons.star_border,
                              color: course.isFavorite ? Colors.amber : null,
                            ),
                            onPressed: () => _toggleFavorite(realIndex),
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
                              setState(
                                () => _courses.remove(course),
                              ); // removed
                              _syncReminders();
                            } else if (result is Course) {
                              setState(() {
                                final i = _courses.indexOf(course);
                                _courses[i] = result; // edited → swap the row
                              });
                              _syncReminders(); // the time may have changed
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
                                      _courses.removeAt(realIndex);
                                      setState(() {});
                                      _syncReminders();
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
