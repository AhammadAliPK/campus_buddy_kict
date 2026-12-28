import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});
  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];
  static const _dayOrder = {
    'Monday': DateTime.monday,
    'Tuesday': DateTime.tuesday,
    'Wednesday': DateTime.wednesday,
    'Thursday': DateTime.thursday,
    'Friday': DateTime.friday,
    'Saturday': DateTime.saturday,
    'Sunday': DateTime.sunday,
  };

  bool _isGrid = false;
  bool _favoritesOnly = false;
  bool _loading = true;
  String? _selectedDay;
  int _undoVersion = 0;
  List<Course> _courses = [];

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    final loaded = await NotesDb.instance.listCourses();
    if (!mounted) return;
    setState(() {
      _courses = loaded;
      _loading = false;
    });
  }

  Future<void> _toggleReminder(Course course) async {
    final idx = _courses.indexOf(course);
    if (idx == -1) return;

    if (course.reminderOn) {
      await ReminderService.cancel(course.code.hashCode);
      final updated = course.copyWith(reminderOn: false);
      await NotesDb.instance.updateCourse(course.code, updated);
      if (!mounted) return;
      setState(() => _courses[idx] = updated);
      return;
    }

    if (course.time.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Set a class time for ${course.code} first')),
      );
      return;
    }

    final permitted = await ReminderService.hasPermission();
    if (!permitted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Notifications are turned off. Enable them in: '
              '${ReminderService.permissionSettingsPath}',
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      return;
    }

    final when = ReminderService.nextClassOccurrence(course.day, course.time)
        .subtract(const Duration(minutes: 15));

    await ReminderService.schedule(
      course.code.hashCode,
      course.code,
      '${course.name} starts in 15 minutes',
      when,
    );

    final updated = course.copyWith(reminderOn: true);
    await NotesDb.instance.updateCourse(course.code, updated);
    if (!mounted) return;
    setState(() => _courses[idx] = updated);
  }

  Future<void> _toggleFavorite(Course course) async {
    final idx = _courses.indexOf(course);
    if (idx == -1) return;
    final updated = course.copyWith(isFavorite: !course.isFavorite);
    await NotesDb.instance.updateCourse(course.code, updated);
    if (!mounted) return;
    setState(() => _courses[idx] = updated);
  }

  Future<void> _toggleEnrolled(Course course) async {
    final idx = _courses.indexOf(course);
    if (idx == -1) return;
    final updated = course.copyWith(enrolled: !course.enrolled);
    await NotesDb.instance.updateCourse(course.code, updated);
    if (!mounted) return;
    setState(() => _courses[idx] = updated);
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (context) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(),
      ),
    );
    if (course == null) return;
    await NotesDb.instance.insertCourse(course);
    if (!mounted) return;
    setState(() => _courses.add(course));
  }

  Future<void> _removeCourse(Course course) async {
    if (course.reminderOn) {
      await ReminderService.cancel(course.code.hashCode);
    }
    await NotesDb.instance.deleteCourse(course.code);
    if (!mounted) return;
    setState(() => _courses.remove(course));
  }

  void _showRowMenu(Course course) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.star),
              title: const Text('Toggle favourite'),
              onTap: () {
                _toggleFavorite(course);
                Navigator.pop(sheetContext);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              onTap: () {
                _removeCourse(course);
                Navigator.pop(sheetContext);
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

    final shown = _courses.where((c) {
      if (_favoritesOnly && !c.isFavorite) return false;
      if (_selectedDay != null && c.day != _selectedDay) return false;
      return true;
    }).toList()
      ..sort(
        (a, b) => (_dayOrder[a.day] ?? 99).compareTo(_dayOrder[b.day] ?? 99),
      );

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _addCourse),
          IconButton(
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list),
            tooltip: 'Grid view',
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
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
                      FilterChip(
                        label: const Text('★ Favourites only'),
                        selected: _favoritesOnly,
                        onSelected: (v) => setState(() => _favoritesOnly = v),
                      ),
                      const SizedBox(width: 8),
                      ..._days.map(
                        (day) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(day.substring(0, 3)),
                            selected: _selectedDay == day,
                            onSelected: (selected) => setState(
                              () => _selectedDay = selected ? day : null,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: _courses.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('No courses — add one below'),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: _addCourse,
                                icon: const Icon(Icons.add),
                                label: const Text('Add a course'),
                              ),
                            ],
                          ),
                        )
                      : shown.isEmpty
                          ? const Center(
                              child: Text('No classes! Alhamdulillah :)'),
                            )
                          : _isGrid
                              // Swipe-remove (Dismissible) is kept in the list view only.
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
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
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
                              : ListView.builder(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  itemCount: shown.length,
                                  itemBuilder: (context, index) {
                                    final course = shown[index];
                                    final shortDay = course.day.length >= 3
                                        ? course.day.substring(0, 3)
                                        : course.day;

                                    return Dismissible(
                                      key: ValueKey(
                                        '${course.code}_$_undoVersion',
                                      ),
                                      direction: DismissDirection.endToStart,
                                      background: Container(
                                        color: Colors.red.shade400,
                                        alignment: Alignment.centerRight,
                                        padding:
                                            const EdgeInsets.only(right: 24),
                                        child: const Icon(
                                          Icons.delete,
                                          color: Colors.white,
                                        ),
                                      ),
                                      confirmDismiss: (_) async {
                                        if (!course.enrolled) return true;
                                        return await showDialog<bool>(
                                              context: context,
                                              builder: (dialogContext) =>
                                                  AlertDialog(
                                                title: const Text(
                                                  'Remove enrolled course?',
                                                ),
                                                content: Text(
                                                  '${course.code} is enrolled — remove anyway?',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                      dialogContext,
                                                      false,
                                                    ),
                                                    child: const Text('Keep'),
                                                  ),
                                                  FilledButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                      dialogContext,
                                                      true,
                                                    ),
                                                    child: const Text('Remove'),
                                                  ),
                                                ],
                                              ),
                                            ) ??
                                            false;
                                      },
                                      onDismissed: (_) async {
                                        final origIndex =
                                            _courses.indexOf(course);
                                        if (origIndex == -1) return;

                                        setState(() {
                                          _courses.removeAt(origIndex);
                                        });
                                        if (course.reminderOn) {
                                          await ReminderService.cancel(
                                            course.code.hashCode,
                                          );
                                        }
                                        await NotesDb.instance.deleteCourse(
                                          course.code,
                                        );

                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context)
                                          ..hideCurrentSnackBar()
                                          ..showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                '${course.code} removed',
                                              ),
                                              action: SnackBarAction(
                                                label: 'UNDO',
                                                onPressed: () async {
                                                  await NotesDb.instance
                                                      .insertCourse(course);
                                                  if (course.reminderOn) {
                                                    await ReminderService
                                                        .restoreCourseReminders(
                                                      [course],
                                                    );
                                                  }
                                                  if (!mounted) return;
                                                  setState(() {
                                                    _undoVersion++;
                                                    final target =
                                                        origIndex.clamp(
                                                      0,
                                                      _courses.length,
                                                    );
                                                    _courses.insert(
                                                      target,
                                                      course,
                                                    );
                                                  });
                                                },
                                              ),
                                            ),
                                          );
                                      },
                                      child: ListTile(
                                        tileColor: index.isOdd
                                            ? Colors.black
                                                .withValues(alpha: 0.03)
                                            : null,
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
                                        subtitle: Text(
                                          '${course.name}\n'
                                          '$shortDay · ${course.time} · ${course.venue}\n'
                                          'Instructor: ${course.instructor ?? 'TBA'}',
                                        ),
                                        isThreeLine: true,
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: Icon(
                                                course.reminderOn
                                                    ? Icons.notifications_active
                                                    : Icons.notifications_none,
                                                color: course.reminderOn
                                                    ? Theme.of(context)
                                                        .colorScheme
                                                        .primary
                                                    : null,
                                              ),
                                              tooltip: 'Class reminder',
                                              onPressed: () =>
                                                  _toggleReminder(course),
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
                                              onPressed: () =>
                                                  _toggleFavorite(course),
                                            ),
                                          ],
                                        ),
                                        onLongPress: () => _showRowMenu(course),
                                        onTap: () async {
                                          final result =
                                              await Navigator.push<Object?>(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  CourseDetailScreen(
                                                course: course,
                                              ),
                                            ),
                                          );
                                          if (result == true) {
                                            await _removeCourse(course);
                                          } else if (result is Course) {
                                            final idx =
                                                _courses.indexOf(course);
                                            await NotesDb.instance.updateCourse(
                                              course.code,
                                              result,
                                            );
                                            if (!mounted) return;
                                            if (idx != -1) {
                                              setState(
                                                () => _courses[idx] = result,
                                              );
                                            }
                                          }
                                        },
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