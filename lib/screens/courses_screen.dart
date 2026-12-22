import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  String _day = 'All';
  bool _favOnly = false;
  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];
  List<Course> _courses = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var courses = await NotesDb.instance.listCourses();
    // shortcut: empty table = first run, so deleting every course reseeds next launch
    if (courses.isEmpty) {
      for (final c in sampleCourses) {
        await NotesDb.instance.insertCourse(c);
      }
      courses = List.of(sampleCourses);
    }
    if (!mounted) return;
    setState(() {
      _courses = courses;
      _loading = false;
    });
  }

  Future<void> _clearFavourites() async {
    final yes = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ConfirmScreen(message: 'Clear all favourites?'),
      ),
    );
    if (yes != true) return; // back arrow pops null, treat as No
    setState(() {
      _courses = _courses.map((c) => c.copyWith(isFavourite: false)).toList();
    });
    for (final c in _courses) {
      await NotesDb.instance.updateCourse(c);
    }
  }

  // detail page answers: true = removed, Course = edited, null = back (no change)
  Future<void> _openDetail(Course course) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );
    if (result == true) {
      setState(() => _courses.remove(course));
      NotesDb.instance.deleteCourse(course.code);
    } else if (result is Course) {
      setState(() => _courses[_courses.indexOf(course)] = result);
      NotesDb.instance.updateCourse(result);
    }
  }

  void _toggleFavourite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavourite: !_courses[index].isFavourite,
      );
    });
    NotesDb.instance.updateCourse(_courses[index]);
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );
    if (course == null) return; // the user cancelled, so do nothing
    setState(() => _courses.add(course));
    await NotesDb.instance.insertCourse(course);
  }

  Future<void> _removeCourse(Course course) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Are you sure?'),
        content: Text('Remove ${course.code}?'),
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
    if (ok != true) return;
    setState(() => _courses.remove(course));
    await NotesDb.instance.deleteCourse(course.code);
  }

  // ignore: unused_element — enrolment toggle returns in Week 10
  void _toggleEnrolled(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
    NotesDb.instance.updateCourse(_courses[index]);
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
    final base = _favOnly
        ? _courses.where((c) => c.isFavourite).toList()
        : _courses;
    final shown = _day == 'All'
        ? ([...base]..sort(
            (a, b) => _days.indexOf(a.days.first) - _days.indexOf(b.days.first),
          ))
        : base.where((c) => c.days.contains(_day)).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _addCourse),
          IconButton(
            icon: const Icon(Icons.star_border),
            tooltip: 'Clear favourites',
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final d in ['All', ..._days])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(d.substring(0, 3)),
                      selected: _day == d,
                      onSelected: (_) => setState(() => _day = d),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('★ favourites only'),
                selected: _favOnly,
                onSelected: (on) => setState(() => _favOnly = on),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _courses.isEmpty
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
                : shown.isEmpty
                ? Center(
                    child: Text(
                      _favOnly
                          ? 'No starred courses'
                          : 'No classes! Alhamdulillah :)',
                    ),
                  )
                : _isGrid
                ? GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisExtent: 240,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemCount: shown.length,
                    itemBuilder: (context, index) {
                      final course = shown[index];
                      return Card(
                        child: InkWell(
                          onTap: () => _openDetail(course),
                          onLongPress: () => _removeCourse(course),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  course.enrolled
                                      ? Icons.check_circle
                                      : course.icon,
                                  size: 28,
                                  color: course.enrolled ? Colors.green : null,
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  course.code,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                Text(
                                  course.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 5,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text('${course.creditHours} CH'),
                                Text(course.time),
                                Text(course.venue),
                                Center(
                                  child: Text(
                                    course.instructor ?? 'TBA',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shown.length,
                    // indexes are positions in `shown` (sorted/filtered), so map
                    // them back to `_courses` through the neighbouring course
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final moved = shown[oldIndex];
                        final rest = [...shown]..remove(moved);
                        _courses.remove(moved);
                        final at = newIndex < rest.length
                            ? _courses.indexOf(rest[newIndex])
                            : (rest.isEmpty
                                  ? _courses.length
                                  : _courses.indexOf(rest.last) + 1);
                        _courses.insert(at, moved);
                      });
                    },
                    itemBuilder: (context, index) {
                      final course = shown[index];
                      final realIndex = _courses.indexOf(course);
                      return Dismissible(
                      key: ValueKey(course.code),
                      direction: DismissDirection.endToStart, // swipe right -> left only
                      background: Container(
                      color: Colors.red.shade400, // revealed behind the row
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
                            false; // tapped outside -> treat as "Keep"
                      },
                      onDismissed: (_) { // swipe finished -> remove it
                      // realIndex, not index: index points into the sorted/filtered `shown` list
                      final removed = _courses.removeAt(realIndex); // remember WHAT you removed
                      setState(() {});
                      NotesDb.instance.deleteCourse(removed.code);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('${removed.code} removed'),
                        action: SnackBarAction(
                          label: 'UNDO',
                          onPressed: () {
                            setState(() => _courses.insert(realIndex, removed));
                            NotesDb.instance.insertCourse(removed);
                          },
                        ),
                      ));
                      },
                      child: ListTile(
                        tileColor: index.isOdd
                            ? Colors.black.withValues(alpha: 0.03)
                            : null,
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .primaryContainer,
                          child: Icon(
                            course.enrolled ? Icons.check_circle : course.icon,
                            color: course.enrolled
                                ? Colors.green
                                : Theme.of(context)
                                      .colorScheme
                                      .onPrimaryContainer,
                          ),
                        ),
                        title: Text(course.code),
                        isThreeLine: true,
                        subtitle: Text(
                          '${course.name} \n'
                          '${course.creditHours} CH · ${course.time} \n'
                          '${course.venue}\n'
                          '${course.instructor ?? 'TBA'}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(course.reminderOn
                                  ? Icons.notifications_active
                                  : Icons.notifications_none),
                              // no startTime -> bell disabled (int.parse('') would throw)
                              onPressed: course.startTime.isEmpty
                                  ? null
                                  : () async {
                                      if (course.reminderOn) {
                                        await ReminderService.cancel(course.code.hashCode);
                                      } else {
                                        if (!await ReminderService.enabled()) {
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(ReminderService.offHint)),
                                          );
                                          return; // bell stays off
                                        }
                                        await ReminderService.scheduleCourse(course);
                                      }
                                      // realIndex, not index: index points into `shown`
                                      setState(() => _courses[realIndex] = _courses[realIndex]
                                          .copyWith(reminderOn: !course.reminderOn));
                                      await NotesDb.instance.updateCourse(_courses[realIndex]);
                                    },
                            ),
                            IconButton(
                              icon: Icon(
                                course.isFavourite ? Icons.star : Icons.star_border,
                                color: course.isFavourite ? Colors.amber : null,
                              ),
                              onPressed: () => _toggleFavourite(realIndex),
                            ),
                          ],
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
                                    _toggleFavourite(realIndex);
                                    Navigator.pop(context); // close the menu
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.delete),
                                  title: const Text('Remove'),
                                  onTap: () {
                                    final removed = _courses.removeAt(realIndex);
                                    setState(() {});
                                    NotesDb.instance.deleteCourse(removed.code);
                                    Navigator.pop(context); // close the menu
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
