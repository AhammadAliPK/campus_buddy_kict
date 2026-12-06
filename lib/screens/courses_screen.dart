import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_clear_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;

  String _selectedDay = 'Monday';

  bool _favOnly = false;

  final List<String> _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

  late List<Course> _courses;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses);
  }

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] =
          _courses[index].copyWith(isFavorite: !_courses[index].isFavorite);
    });
  }

  void _toggleEnrolled(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(),
      ),
    );
    if (course == null) return;
    setState(() => _courses.add(course));
  }

  Future<void> _removeCourse(Course course) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Are you sure?'),
        content: Text('Remove ${course.code} from your courses?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (sure != true) return;
    setState(() => _courses.remove(course));
  }


  Future<void> _openDetail(Course course) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: course),
      ),
    );
    if (result == null) return; // back button: nothing changes

    final i = _courses.indexOf(course);
    if (i == -1) return;

    if (result == true) {
      setState(() => _courses.removeAt(i));
    } else if (result is Course) {
      setState(() => _courses[i] = result);
    }
  }

  Future<void> _clearFavourites() async {
    final sure = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ConfirmClearScreen()),
    );
    if (sure != true || !mounted) return;
    setState(() {
      _courses = _courses.map((c) => c.copyWith(isFavorite: false)).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    // A course has one entry per class day, so key by code to count it once
    final chByCode = {for (final c in _courses) c.code: c.creditHours};
    final totalCh = chByCode.values.fold<int>(0, (sum, ch) => sum + ch);

    final enrolledChByCode = {
      for (final c in _courses)
        if (c.enrolled) c.code: c.creditHours,
    };
    final enrolledCh =
        enrolledChByCode.values.fold<int>(0, (sum, ch) => sum + ch);

    final shown = _courses
        .where((c) => c.day == _selectedDay && (!_favOnly || c.isFavorite))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear_all),
            tooltip: 'Clear all favourites',
            onPressed: _clearFavourites,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add course',
            onPressed: _addCourse,
          ),
          IconButton(
            icon: Icon(_isGrid ? Icons.grid_on : Icons.list),
            tooltip: 'Toggle view',
            onPressed: () {
              setState(() {
                _isGrid = !_isGrid;
              });
            },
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
                '${chByCode.length} courses ·$totalCh credit hours\n'
                'Enrolled: $enrolledCh CH',
              ),
            ),
          ),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                ..._days.map((day) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: FilterChip(
                      label: Text(day),
                      selected: _selectedDay == day,
                      onSelected: (bool selected) {
                        setState(() {
                          _selectedDay = day;
                        });
                      },
                    ),
                  );
                }),
                FilterChip(
                  label: const Text('★ favourites only'),
                  selected: _favOnly,
                  onSelected: (bool selected) {
                    setState(() {
                      _favOnly = selected;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: _courses.isEmpty                               // ← NEW (HW 2)
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'No courses — add one below',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _addCourse, // the Week 5 add popup
                          icon: const Icon(Icons.add),
                          label: const Text('Add course'),
                        ),
                      ],
                    ),
                  )                                                // ← NEW (HW 2)
                : shown.isEmpty
                ? const Center(
                    child: Text(
                      'No classes! Alhamdulillah :)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  )
                : _isGrid
                    // Swipe-to-remove (Dismissible) is list view only; it doesn't work well in a grid.
                    ? GridView.builder(
                        padding: const EdgeInsets.all(8),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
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
                                        fontWeight: FontWeight.bold),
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
                    : ReorderableListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: shown.length,
                        onReorderItem: (oldIndex, newIndex) {
                          // oldIndex/newIndex are positions in `shown` (filtered),
                          // so reorder `shown`, then write it back into the same
                          // slots of _courses that those courses occupied.
                          setState(() {
                            final slots =
                                shown.map((c) => _courses.indexOf(c)).toList();
                            final reordered = List.of(shown);
                            final moved = reordered.removeAt(oldIndex);
                            reordered.insert(newIndex, moved);
                            for (var k = 0; k < slots.length; k++) {
                              _courses[slots[k]] = reordered[k];
                            }
                          });
                        },
                        itemBuilder: (context, index) {
                          final course = shown[index];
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
                                return true; // not enrolled -> just remove it
                              }
                              return await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Remove enrolled course?'),
                                      content: Text(
                                          '${course.code} is enrolled — remove anyway?'),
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
                                  false; // dialog closed by tapping outside -> "Keep"
                            },
                            onDismissed: (_) {
                              // position in _courses, not in the filtered `shown`
                              final i = _courses.indexOf(course);
                              final removed = _courses.removeAt(i); // remember WHAT you removed
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text('${removed.code} removed'),
                                action: SnackBarAction(
                                  label: 'UNDO',
                                  onPressed: () =>
                                      setState(() => _courses.insert(i, removed)),
                                ),
                              ));
                            },
                            child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  Theme.of(context).colorScheme.primaryContainer,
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
                            title: Text(course.code),
                            subtitle: Text(
                              '${course.day.substring(0, 3)} ${course.time} · ${course.venue}\n'
                              'Instructor: ${course.instructor ?? 'TBA'} · ${course.creditHours} CH',
                            ),
                            isThreeLine: true,
                            trailing: IconButton(
                              icon: Icon(
                                course.isFavorite ? Icons.star : Icons.star_border,
                                color: course.isFavorite ? Colors.amber : null,
                              ),
                              onPressed: () =>
                                  _toggleFavorite(_courses.indexOf(course)),
                            ),
                            onTap: () => _openDetail(course),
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
                                        _toggleFavorite(_courses.indexOf(course));
                                        Navigator.pop(context); // close the menu
                                      },
                                    ),
                                    ListTile(
                                      leading: const Icon(Icons.delete),
                                      title: const Text('Remove'),
                                      onTap: () {
                                        setState(() => _courses.remove(course));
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