import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
 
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
 
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});
 
  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}
 
class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  bool _favOnly = false; // Homework 3: "favourites only" chip
  String? _filterDay; // null = all days
  late List<Course> _courses;
 
  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses); // our own copy, safe to change
    // Exercise: sort by day ONCE here (it used to happen in every build).
    // If build() kept sorting, every drag would snap back to day order.
    _courses.sort((a, b) => _dayRank(a.day).compareTo(_dayRank(b.day)));
  }
 
  // The list on screen is a filtered view, so find the course in _courses
  // instead of trusting the row number.
  int _indexOf(Course course) => _courses.indexOf(course);
 
  void _toggleFavorite(Course course) {
    final i = _indexOf(course);
    setState(() {
      _courses[i] = _courses[i].copyWith(isFavorite: !_courses[i].isFavorite);
    });
  }
 
  void _toggleEnrolled(Course course) {
    final i = _indexOf(course);
    setState(() {
      _courses[i] = _courses[i].copyWith(enrolled: !_courses[i].enrolled);
    });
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
  }
 
  // Week 9 Step 2 + 4: swipe finished -> remove the course, offer UNDO.
  // The list on screen is filtered and sorted, so the row number is NOT the
  // position in _courses: find the course itself, like _toggleFavorite does.
  void _removeWithUndo(Course course) {
    final i = _indexOf(course);
    if (i == -1) return;
    final removed = _courses.removeAt(i); // remember WHAT you removed
    setState(() {});
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${removed.code} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          // clamp: if more rows went since, put it back at the end instead
          // of crashing (the PDF's "UNDO crashes after more swipes" row)
          onPressed: () => setState(
            () => _courses.insert(i.clamp(0, _courses.length), removed),
          ),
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
                Navigator.pop(context); // close the menu
              },
            ),
          ],
        ),
      ),
    );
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
            child: _courses.isEmpty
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
 