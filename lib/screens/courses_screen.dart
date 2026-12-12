// Muhammad Naqib bin Rosli · 2310795
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  late List<Course> _courses;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses); // our own copy, safe to change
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

  // Detail page can answer: true (remove), a Course (edited), or null (back)
  Future<void> _openDetail(int index) async {
    final course = _courses[index]; // capture BEFORE await
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: course),
      ),
    );
    if (result == true) {
      setState(() => _courses.remove(course));
    } else if (result is Course) {
      setState(() {
        final i = _courses.indexOf(course);
        if (i != -1) _courses[i] = result;
      });
    }
  }

  Future<void> _clearFavorites() async {
    final yes = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const ConfirmScreen(message: 'Clear all favourites?'),
      ),
    );
    if (yes != true) return;
    setState(() {
      _courses = _courses.map((c) => c.copyWith(isFavorite: false)).toList();
    });
  }

  // Week 9 Step 3: ask first if the course is enrolled
  Future<bool> _confirmRemove(Course course) async {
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
        false; // tapped outside the dialog -> treat as "Keep"
  }

  // Week 9 Step 4: remove + UNDO snack bar
  void _removeWithUndo(int index) {
    final removed = _courses.removeAt(index); // remember WHAT you removed
    setState(() {});
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${removed.code} removed'),
      action: SnackBarAction(
        label: 'UNDO',
        onPressed: () => setState(() {
          // clamp so UNDO never crashes if the list got shorter
          final at = index > _courses.length ? _courses.length : index;
          _courses.insert(at, removed);
        }),
      ),
    ));
  }

  // Week 9 Step 6: long-press menu
  void _showRowMenu(int index) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.star),
            title: const Text('Toggle favourite'),
            onTap: () {
              _toggleFavorite(index);
              Navigator.pop(context); // close the menu
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete),
            title: const Text('Remove'),
            onTap: () {
              _courses.removeAt(index);
              setState(() {});
              Navigator.pop(context); // close the menu
            },
          ),
        ]),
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
            icon: const Icon(Icons.star_border),
            tooltip: 'Clear all favourites',
            onPressed: _clearFavorites,
          ),
          IconButton(
            icon: _isGrid ? const Icon(Icons.list) : const Icon(Icons.grid_on),
            tooltip: _isGrid ? 'List view' : 'Grid view',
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
                textAlign: TextAlign.center,
              ),
            ),
          ),
          Expanded(
            child: _isGrid
                // Swipe-to-remove is list view only: Dismissible doesn't work well in a grid
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                    ),
                    itemCount: _courses.length,
                    itemBuilder: (context, index) {
                      final course = _courses[index];
                      return Card(
                        child: InkWell(
                          onTap: () => _openDetail(index),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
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
                        ),
                      );
                    },
                  )
                // Exercise: reorderable timetable (long-press + drag)
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _courses.length,
                    onReorder: (oldIndex, newIndex) {
                      setState(() {
                        final moved = _courses.removeAt(oldIndex);
                        if (newIndex > oldIndex) newIndex--; // the famous fix
                        _courses.insert(newIndex, moved);
                      });
                    },
                    itemBuilder: (context, index) {
                      final course = _courses[index];
                      return Dismissible(
                        key: ValueKey(course.code), // key by code, never index
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red.shade400,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child:
                              const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (_) => _confirmRemove(course),
                        onDismissed: (_) => _removeWithUndo(index),
                        child: ListTile(
                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,
                          // tap the round icon = enroll / un-enroll
                          leading: GestureDetector(
                            onTap: () => _toggleEnrolled(index),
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
                          subtitle: Text('${course.name} · ${course.day}'),
                          trailing: IconButton(
                            icon: Icon(
                              course.isFavorite
                                  ? Icons.star
                                  : Icons.star_border,
                              color: course.isFavorite ? Colors.amber : null,
                            ),
                            onPressed: () => _toggleFavorite(index),
                          ),
                          onTap: () => _openDetail(index),
                          onLongPress: () => _showRowMenu(index), // Step 6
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