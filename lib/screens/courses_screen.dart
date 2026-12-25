import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; // Week 10 Step 15
import 'package:campus_buddy_kict/services/notes_db.dart'; // Week 11 HW1

// Day filter from Week 4, picked by tapping the day chips.
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

const _dayOrder = {
  'Monday': 1,
  'Tuesday': 2,
  'Wednesday': 3,
  'Thursday': 4,
  'Friday': 5,
  'Saturday': 6,
  'Sunday': 7,
};

// Works for 'Monday' and for 'Tuesday/Thursday' (uses the first day found).
int _dayRank(String day) {
  var rank = 8;
  _dayOrder.forEach((name, order) {
    if (day.contains(name) && order < rank) rank = order;
  });
  return rank;
}

// Week 4 homework 1: 'Tuesday/Thursday' -> 'Tue/Thu', '09:00–10:30' -> '09:00'.
String _shortDay(String day) =>
    day.split('/').map((d) => d.length > 3 ? d.substring(0, 3) : d).join('/');

String _startTime(String time) =>
    time.split(RegExp(r'\s*[–-]\s*')).first.trim();

// Week 10 Exercise: weekday-correct next class.
// (Week 11 HW2: moved out of the State so shell_screen can use it too.)
// Works for 'Monday' and for 'Tuesday/Thursday' (picks the sooner day).
// Same day + still ahead -> today; otherwise later in the week (max 7 days).
//
// Test examples:
// 1. 'Monday' 09:00, asked Monday 08:00    -> today (Monday) 09:00
// 2. 'Monday' 09:00, asked Monday 10:00    -> next Monday 09:00 (+7 days)
// 3. 'Friday' 11:30, asked Tuesday 20:00   -> this Friday 11:30 (+3 days)
// 4. 'Tuesday/Thursday' 15:30, asked Wednesday 12:00 -> Thursday 15:30
DateTime nextOccurrence(String day, String time, {DateTime? now}) {
  const weekdays = {
    'Monday': DateTime.monday,
    'Tuesday': DateTime.tuesday,
    'Wednesday': DateTime.wednesday,
    'Thursday': DateTime.thursday,
    'Friday': DateTime.friday,
    'Saturday': DateTime.saturday,
    'Sunday': DateTime.sunday,
  };
  final parts = _startTime(time).split(':');
  final hour = int.parse(parts[0]);
  final minute = int.parse(parts[1]);
  now ??= DateTime.now();

  DateTime? best;
  weekdays.forEach((name, weekday) {
    if (!day.contains(name)) return;
    final daysAhead = (weekday - now!.weekday + 7) % 7; // 0 = today
    var when = DateTime(
        now.year, now.month, now.day + daysAhead, hour, minute);
    // today but already started -> same day next week
    if (!when.isAfter(now)) {
      when = DateTime(
          now.year, now.month, now.day + daysAhead + 7, hour, minute);
    }
    if (best == null || when.isBefore(best!)) best = when;
  });

  // No day name found (e.g. empty): fall back to today / tomorrow
  if (best == null) {
    var when = DateTime(now.year, now.month, now.day, hour, minute);
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    return when;
  }
  return best!;
}

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  bool _favOnly = false; // Homework 3: "favourites only" chip
  String? _filterDay; // null = all days
  List<Course> _courses = []; // Week 11 HW1: filled from the database
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  // Week 11 Homework 1: load from the database; first run (empty) -> seed
  Future<void> _loadCourses() async {
    var courses = await NotesDb.instance.loadCourses();
    if (courses.isEmpty) {
      courses = List.of(sampleCourses); // our own copy, safe to change
      // Exercise: sort by day ONCE here (it used to happen in every build).
      // If build() kept sorting, every drag would snap back to day order.
      courses.sort((a, b) => _dayRank(a.day).compareTo(_dayRank(b.day)));
      await NotesDb.instance.saveCourses(courses);
    }
    if (!mounted) return;
    setState(() {
      _courses = courses;
      _loading = false;
    });
  }

  // Week 11 Homework 1: every change (add, star, remove, ...) is written
  void _persist() => NotesDb.instance.saveCourses(_courses);

  // The list on screen is a filtered view, so find the course in _courses
  // instead of trusting the row number.
  int _indexOf(Course course) => _courses.indexOf(course);

  void _toggleFavorite(Course course) {
    final i = _indexOf(course);
    setState(() {
      _courses[i] = _courses[i].copyWith(isFavorite: !_courses[i].isFavorite);
    });
    _persist();
  }

  void _toggleEnrolled(Course course) {
    final i = _indexOf(course);
    setState(() {
      _courses[i] = _courses[i].copyWith(enrolled: !_courses[i].enrolled);
    });
    _persist();
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );
    if (course == null) return; // the user cancelled, so do nothing
    // Exercise: build() no longer sorts, so slot the new course in by day
    // (before the first course on a later day) instead of at the very end.
    final at = _courses.indexWhere(
      (c) => _dayRank(c.day) > _dayRank(course.day),
    );
    setState(() => _courses.insert(at == -1 ? _courses.length : at, course));
    _persist();
  }

  // Step 5 + Homework 2: tap a row -> detail page -> it may answer.
  // Capture the course (not the row number) before await, because the list
  // on screen is filtered and sorted.
  Future<void> _openDetail(Course course) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );
    final i = _indexOf(course);
    if (i == -1) return; // course is gone already
    if (result == true) {
      setState(() => _courses.removeAt(i)); // "Remove this course"
    } else if (result is Course) {
      setState(() => _courses[i] = result); // edited copy replaces the row
    }
    _persist();
    // null = back button = nothing changes
  }

  // Exercise: this button works here because this State owns _courses.
  Future<void> _clearFavourites() async {
    final yes = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ConfirmScreen(question: 'Clear all favourites?'),
      ),
    );
    if (yes != true) return;
    setState(() {
      _courses = _courses.map((c) => c.copyWith(isFavorite: false)).toList();
    });
    _persist();
  }

  // Week 9 Step 2 + 4: swipe finished -> remove the course, offer UNDO.
  // The list on screen is filtered and sorted, so the row number is NOT the
  // position in _courses: find the course itself, like _toggleFavorite does.
  void _removeWithUndo(Course course) {
    final i = _indexOf(course);
    if (i == -1) return;
    final removed = _courses.removeAt(i); // remember WHAT you removed
    setState(() {});
    _persist();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${removed.code} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          // clamp: if more rows went since, put it back at the end instead
          // of crashing (the PDF's "UNDO crashes after more swipes" row)
          onPressed: () {
            setState(
              () => _courses.insert(i.clamp(0, _courses.length), removed),
            );
            _persist();
          },
        ),
      ),
    );
  }

  // Week 9 Step 3: ask first, but only for an enrolled course.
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

  // Exercise: drag-to-reorder. onReorderItem's newIndex is already adjusted
  // for the removal (no "if (newIndex > oldIndex) newIndex--;" needed).
  // The indexes are positions in [shown] (the filtered list on screen), so
  // reorder that list, then write it back into the same slots of _courses.
  // With no filter on, this is exactly the PDF's removeAt + insert.
  void _reorder(List<Course> shown, int oldIndex, int newIndex) {
    setState(() {
      final slots = [for (final c in shown) _indexOf(c)]; // where they live
      final moved = shown.removeAt(oldIndex);
      shown.insert(newIndex, moved);
      for (var k = 0; k < slots.length; k++) {
        _courses[slots[k]] = shown[k];
      }
    });
    _persist();
  }

  // Week 9 Step 6: long-press a row -> menu slides up from the bottom.
  void _showCourseMenu(Course course) {
    showModalBottomSheet(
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
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              onTap: () {
                _courses.remove(course);
                setState(() {});
                _persist();
                Navigator.pop(context); // close the menu
              },
            ),
          ],
        ),
      ),
    );
  }

  DateTime _nextOccurrence(String day, String time) =>
      nextOccurrence(day, time);

  // Week 10 Step 15: bell on -> schedule 15 min before class; bell off -> cancel
  Future<void> _toggleReminder(Course course) async {
    // Homework 2: notifications switched off -> say how to fix it,
    // never fail silently
    if (!course.reminderOn && !await ReminderService.areEnabled()) {
      if (!mounted) return;
      final isIos = Theme.of(context).platform == TargetPlatform.iOS;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          content: Text(isIos
              ? 'Notifications are off. Turn them on: Settings -> '
                  'Notifications -> Campus Buddy KICT'
              : 'Notifications are off. Turn them on: Settings -> Apps -> '
                  'Campus Buddy KICT -> Notifications'),
        ),
      );
      return; // bell stays off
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
    final i = _indexOf(course); // the list on screen is filtered + sorted
    if (i == -1) return;
    setState(() =>
        _courses[i] = _courses[i].copyWith(reminderOn: !course.reminderOn));
    _persist(); // Week 11 HW2: the bell survives a restart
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

    // Day filter + favourites filter, all on _courses. No sort here any more
    // (Exercise): the order on screen is YOUR order, so dragging sticks.
    final shown = _courses
        .where((c) => _filterDay == null || c.day.contains(_filterDay!))
        .where((c) => !_favOnly || c.isFavorite)
        .toList();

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
                '${_courses.length} courses · $totalCh credit hours\n'
                'Enrolled: $enrolledCh CH',
              ),
            ),
          ),
          // Day chips (Week 4) + favourites chip (Week 5), one scrollable row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('All'),
                    selected: _filterDay == null,
                    onSelected: (_) => setState(() => _filterDay = null),
                  ),
                ),
                for (final day in _days)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(day.substring(0, 3)),
                      selected: _filterDay == day,
                      onSelected: (_) => setState(() => _filterDay = day),
                    ),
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
            // Homework 2: NO courses at all (everything swiped away) gets
            // its own empty state with a way out. "Nothing matches the
            // filter" keeps the old message.
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _courses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.inbox_outlined, size: 56),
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
                // Swipe-to-remove (Dismissible) is list view only: it
                // does not really work in a grid, so the grid has none.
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
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _openDetail(course),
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
                        ),
                      );
                    },
                  )
                // Exercise: ReorderableListView.builder. Same padding, same
                // itemCount, same itemBuilder, plus onReorderItem. The
                // ValueKey(course.code) on each Dismissible is the key it needs.
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shown.length,
                    // We draw our own handle (above), so turn off the
                    // built-in long-press drag that loses to the menu anyway.
                    buildDefaultDragHandles: false,
                    onReorderItem: (oldIndex, newIndex) =>
                        _reorder(shown, oldIndex, newIndex),
                    itemBuilder: (context, index) {
                      final course = shown[index];
                      // Week 9 Step 2: the row is now a Dismissible.
                      // Key by the course CODE, never by the index.
                      return Dismissible(
                        key: ValueKey(course.code),
                        direction:
                            DismissDirection.endToStart, // right -> left only
                        background: Container(
                          color: Colors.red.shade400, // revealed behind the row
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        // Step 3: runs between the swipe and onDismissed
                        confirmDismiss: (_) => _confirmSwipe(course),
                        // Step 4: remove + UNDO snack bar
                        onDismissed: (_) => _removeWithUndo(course),
                        child: ListTile(
                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,
                          // Tap the circle to enrol (the row tap now opens details)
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
                          isThreeLine: true,
                          subtitle: Text(
                            '${course.name} · ${course.creditHours} CH\n'
                            '${_shortDay(course.day)} ${_startTime(course.time)}'
                            ' · ${course.venue} · '
                            '${course.instructor ?? 'TBA'}',
                          ),
                          // Exercise: the long-press menu (Step 6) wins the
                          // long-press, so a held row never starts dragging.
                          // Fix without losing the menu: a drag handle. Touch
                          // the handle and drag right away to reorder.
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Week 10 Step 14: the bell, grey when off
                              IconButton(
                                icon: Icon(course.reminderOn
                                    ? Icons.notifications_active
                                    : Icons.notifications_none),
                                tooltip: 'Remind me 15 min before',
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
                              ReorderableDragStartListener(
                                index: index,
                                child: const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Icon(Icons.drag_handle),
                                ),
                              ),
                            ],
                          ),
                          onTap: () => _openDetail(course),
                          // Step 6: long-press -> bottom sheet menu
                          onLongPress: () => _showCourseMenu(course),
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
