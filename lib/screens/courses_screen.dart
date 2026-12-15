import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/app_db.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_clear_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  List<Course> _courses = [];
  bool _loading = true;
  bool _isGrid = false;

  @override
  void initState() {
    super.initState();
    _reloadCourses();
  }

  Future<void> _reloadCourses() async {
    final items = await AppDb.instance.listCourses();
    if (!mounted) return;
    setState(() {
      _courses = items;
      _loading = false;
    });
  }

  Future<void> _toggleFavorite(Course course) async {
    await AppDb.instance.updateCourse(
      course.copyWith(starred: !course.starred),
    );
    await _reloadCourses();
  }

  DateTime _nextOccurrence(String day, String time) {
    const weekdays = {
      'monday': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'friday': DateTime.friday,
      'saturday': DateTime.saturday,
      'sunday': DateTime.sunday,
    };

    final targetWeekday = weekdays[day.toLowerCase()] ?? DateTime.now().weekday;
    final parts = time.split(':');
    final now = DateTime.now();

    final daysAhead = (targetWeekday - now.weekday) % 7;
    var when = DateTime(
      now.year,
      now.month,
      now.day + daysAhead,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 7));
    }
    return when;
  }

  Future<void> _showAddCourseDialog() async {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final chCtrl = TextEditingController(text: '3');

    final added = await showDialog<Course>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add course'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'Course code'),
              textCapitalization: TextCapitalization.characters,
            ),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Course name'),
            ),
            TextField(
              controller: chCtrl,
              decoration: const InputDecoration(labelText: 'Credit hours'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final code = codeCtrl.text.trim();
              final name = nameCtrl.text.trim();
              final ch = int.tryParse(chCtrl.text.trim()) ?? 3;
              if (code.isEmpty || name.isEmpty) return;
              Navigator.pop(
                context,
                Course(code, name, ch, 'Monday', Icons.book),
              );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    codeCtrl.dispose();
    nameCtrl.dispose();
    chCtrl.dispose();

    if (added != null) {
      await AppDb.instance.insertCourse(added);
      await _reloadCourses();
    }
  }

  @override
  Widget build(BuildContext context) {
    int totalCh = 0;
    for (final c in _courses) {
      totalCh = totalCh + c.creditHours;
    }

    final shown = _courses.where((c) => c.day == 'Monday').toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: () async {
              final confirm = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) => const ConfirmClearScreen(),
                ),
              );

              if (confirm == true) {
                await AppDb.instance.clearCourses();
                await _reloadCourses();
              }
            },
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
              child: Text('${_courses.length} courses \n$totalCh credit hours'),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : shown.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('No courses - add one below'),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _showAddCourseDialog,
                          icon: const Icon(Icons.add),
                          label: const Text('Add course'),
                        ),
                      ],
                    ),
                  )
                : _isGrid
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.2,
                        ),
                    itemCount: shown.length,
                    itemBuilder: (context, index) {
                      final course = shown[index];
                      return Card(
                        child: InkWell(
                          onTap: () async {
                            final removed = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    CourseDetailScreen(course: course),
                              ),
                            );

                            if (removed == true) {
                              await AppDb.instance.deleteCourse(course.code);
                            }
                            await _reloadCourses();
                          },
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
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shown.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        if (oldIndex == newIndex) return;
                        final moved = shown[oldIndex];
                        final target = shown[newIndex];
                        _courses.remove(moved);
                        final targetIndex = _courses.indexOf(target);
                        _courses.insert(
                          newIndex > oldIndex ? targetIndex + 1 : targetIndex,
                          moved,
                        );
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
                            return true;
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
                              false;
                        },
                        onDismissed: (_) async {
                          await AppDb.instance.deleteCourse(course.code);
                          await _reloadCourses();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${course.code} removed'),
                              action: SnackBarAction(
                                label: 'UNDO',
                                onPressed: () async {
                                  await AppDb.instance.insertCourse(course);
                                  await _reloadCourses();
                                },
                              ),
                            ),
                          );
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
                              course.icon,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            ),
                          ),
                          title: Text(course.code),
                          subtitle: Text(
                            '${course.name} ${course.creditHours} CH',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                ),
                                onPressed: () async {
                                  final allowed =
                                      await ReminderService.hasPermission();
                                  if (!allowed) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            ReminderService
                                                .permissionDeniedMessage,
                                          ),
                                        ),
                                      );
                                    return;
                                  }

                                  if (course.time.isEmpty) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'No class time set for ${course.code}',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  if (course.reminderOn) {
                                    await ReminderService.cancel(
                                      course.code.hashCode,
                                    );
                                  } else {
                                    final when = _nextOccurrence(
                                      course.day,
                                      course.time,
                                    ).subtract(const Duration(minutes: 15));
                                    await ReminderService.schedule(
                                      course.code.hashCode,
                                      course.code,
                                      '${course.name} starts in 15 minutes',
                                      when,
                                    );
                                  }
                                  await AppDb.instance.updateCourse(
                                    course.copyWith(
                                      reminderOn: !course.reminderOn,
                                    ),
                                  );
                                  await _reloadCourses();
                                },
                              ),
                              if (course.starred)
                                const Padding(
                                  padding: EdgeInsets.only(right: 6),
                                  child: Icon(
                                    Icons.star,
                                    color: Colors.amber,
                                    size: 18,
                                  ),
                                ),
                              Text(course.day),
                            ],
                          ),
                          onLongPress: () => showModalBottomSheet(
                            context: context,
                            builder: (context) => SafeArea(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    leading: const Icon(Icons.star),
                                    title: const Text('Toggle favourite'),
                                    onTap: () async {
                                      Navigator.pop(context);
                                      await _toggleFavorite(course);
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.delete),
                                    title: const Text('Remove'),
                                    onTap: () async {
                                      Navigator.pop(context);
                                      await AppDb.instance.deleteCourse(
                                        course.code,
                                      );
                                      await _reloadCourses();
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          onTap: () async {
                            final removed = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    CourseDetailScreen(course: course),
                              ),
                            );

                            if (removed == true) {
                              await AppDb.instance.deleteCourse(course.code);
                            }
                            await _reloadCourses();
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
