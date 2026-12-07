import 'dart:math';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;

  // Week 9: reorder mode swaps the list for a drag-to-reorder list.
  bool _reorder = false;

  // sampleCourses is const (frozen), so work on a copy we may change.
  List<Course> _courses = List.of(sampleCourses);

  // "Which day am I free?" — null shows every course.
  String? _dayFilter;

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

  // 0.5 -> "0.5", 3.0 -> "3"
  String _ch(double ch) => ch == ch.truncate() ? '${ch.toInt()}' : '$ch';

  // Replace, don't edit: swap the course for a copy with one difference.
  void _replace(Course old, Course updated) {
    setState(() {
      final i = _courses.indexWhere((c) => identical(c, old));
      _courses[i] = updated;
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (context) => const AddCourseDialog(),
    );
    if (course != null) {
      setState(() => _courses = [..._courses, course]);
    }
  }

  // Capture the course (not its position) before awaiting: the list may be
  // filtered, so an index into `shown` is not an index into _courses.
  Future<void> _openDetail(Course course) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: course),
      ),
    );
    if (result == true) {
      setState(() => _courses.removeAt(_courses.indexOf(course)));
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${course.code} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () => setState(
              () => _courses.insert(min(index, _courses.length), course)),
        ),
        duration: const Duration(seconds: 4),
      ));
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
              title: Text(course.code,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(course.name),
            ),
            ListTile(
              leading: Icon(course.starred ? Icons.star_border : Icons.star),
              title: Text(course.starred ? 'Remove star' : 'Star'),
              onTap: () {
                Navigator.pop(sheetContext);
                _replace(course, course.copyWith(starred: !course.starred));
              },
            ),
            ListTile(
              leading: Icon(course.enrolled
                  ? Icons.check_box_outline_blank
                  : Icons.check_box),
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

  void _toggleReorder() {
    if (!_reorder && _dayFilter != null) {
      // The order of a filtered subset isn't meaningful.
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
            content: Text('Clear the day filter (All) to reorder')));
      return;
    }
    setState(() => _reorder = !_reorder);
  }

  // Week 9: ReorderableListView — long-press a row, then drag it.
  Widget _buildReorderList() {
    return ReorderableListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: _courses.length,
      // We draw our own handle (below), so turn off the default long-press.
      buildDefaultDragHandles: false,
      // onReorderItem is the current API: unlike the older onReorder it already
      // applies the handout's `if (newIndex > oldIndex) newIndex--` fix.
      onReorderItem: (oldIndex, newIndex) {
        setState(() {
          final moved = _courses.removeAt(oldIndex);
          _courses.insert(newIndex, moved);
        });
      },
      itemBuilder: (context, index) {
        final course = _courses[index];
        return ListTile(
          key: ObjectKey(course), // every child needs a key
          leading: Icon(course.icon),
          title: Text(course.code),
          subtitle: Text(course.name),
          // Dragging this handle starts the reorder straight away.
          trailing: ReorderableDragStartListener(
            index: index,
            child: const Icon(Icons.drag_handle),
          ),
        );
      },
    );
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
      setState(() {
        _courses = [
          for (final c in _courses) c.starred ? c.copyWith(starred: false) : c,
        ];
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
            icon: Icon(_reorder ? Icons.done : Icons.swap_vert),
            tooltip: _reorder ? 'Done reordering' : 'Reorder',
            onPressed: _toggleReorder,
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
                      '${_courses.length} courses · ${_ch(totalCh)} credit hours'),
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
            child: shown.isEmpty
                ? const Center(child: Text('No classes! Alhamdulillah :)'))
                : (_reorder && !_isGrid)
                ? _buildReorderList()
                : _isGrid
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
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(course.icon, size: 40),
                                      const SizedBox(height: 8),
                                      Text(course.code,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                      Text(course.name,
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  top: 0,
                                  right: 0,
                                  child: IconButton(
                                    tooltip: 'Star',
                                    icon: Icon(course.starred
                                        ? Icons.star
                                        : Icons.star_border),
                                    color: course.starred
                                        ? Colors.amber.shade700
                                        : null,
                                    onPressed: () => _replace(
                                      course,
                                      course.copyWith(
                                          starred: !course.starred),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: shown.length,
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
                                child: Icon(course.icon,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer),
                              ),
                            ),
                            title: Text(course.code),
                            subtitle: Text(
                                '${course.name}\n'
                                '${course.day} · ${course.time} · ${course.venue}\n'
                                'Instructor: ${course.instructor ?? 'TBA'}'),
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
                                        course.copyWith(
                                            starred: !course.starred),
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
                            // Course codes may repeat (Add course allows it),
                            // so key by the object itself, not the code.
                            key: ObjectKey(course),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Colors.red,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              child:
                                  const Icon(Icons.delete, color: Colors.white),
                            ),
                            confirmDismiss: (_) async {
                              if (course.enrolled) {
                                // Guard: enrolled courses can't be swiped away.
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(SnackBar(
                                    content: Text(
                                        '${course.code} is enrolled — untick it first'),
                                  ));
                                return false;
                              }
                              return true;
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
