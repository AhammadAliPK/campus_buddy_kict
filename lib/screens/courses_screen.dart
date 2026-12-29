import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late List<Course> _courses;
  final Set<String> _favoriteCodes = <String>{};

  @override
  void initState() {
    super.initState();
    _courses = List<Course>.from(sampleCourses);
  }

  void _toggleFavorite(String code) {
    setState(() {
      if (_favoriteCodes.contains(code)) {
        _favoriteCodes.remove(code);
      } else {
        _favoriteCodes.add(code);
      }
    });
  }

  DateTime? _nextOccurrence(String dayName, String timeStr) {
    if (timeStr.isEmpty || !timeStr.contains(':')) return null;
    final parts = timeStr.split(':');
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;

    const weekdays = <String, int>{
      'Monday': DateTime.monday,
      'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday,
      'Thursday': DateTime.thursday,
      'Friday': DateTime.friday,
      'Saturday': DateTime.saturday,
      'Sunday': DateTime.sunday,
    };

    final targetWeekday = weekdays[dayName];
    if (targetWeekday == null) return null;

    final now = DateTime.now();
    int daysAhead = (targetWeekday - now.weekday + 7) % 7;
    var candidate = DateTime(now.year, now.month, now.day, hour, minute)
        .add(Duration(days: daysAhead));

    if (!candidate.isAfter(now.add(const Duration(minutes: 15)))) {
      candidate = candidate.add(const Duration(days: 7));
    }
    return candidate;
  }

  Future<void> _toggleReminder(int index) async {
    final course = _courses[index];
    final nextState = !course.reminderOn;

    if (nextState) {
      final classTime = _nextOccurrence(course.day, course.time);
      if (classTime == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No valid class time set for ${course.code}')),
        );
        return;
      }

      final remindAt = classTime.subtract(const Duration(minutes: 15));
      await ReminderService.schedule(
        course.code.hashCode,
        '${course.code} in 15 mins',
        '${course.title} (${course.day} at ${course.time})',
        remindAt,
      );

      setState(() {
        _courses[index] = course.copyWith(reminderOn: true);
      });

      if (!mounted) return;
      final hh = remindAt.hour.toString().padLeft(2, '0');
      final mm = remindAt.minute.toString().padLeft(2, '0');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Reminder set for ${course.code} (${course.day} at $hh:$mm)',
          ),
        ),
      );
    } else {
      await ReminderService.cancel(course.code.hashCode);
      setState(() {
        _courses[index] = course.copyWith(reminderOn: false);
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reminder off for ${course.code}')),
      );
    }
  }

  void _openMenu(BuildContext context, int index) {
    final course = _courses[index];
    final isFav = _favoriteCodes.contains(course.code);

    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                course.reminderOn
                    ? Icons.notifications_active
                    : Icons.notifications_none,
              ),
              title: Text(
                course.reminderOn ? 'Turn off reminder' : 'Remind 15m before',
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _toggleReminder(index);
              },
            ),
            ListTile(
              leading: Icon(isFav ? Icons.star : Icons.star_border),
              title: const Text('Toggle favourite'),
              onTap: () {
                _toggleFavorite(course.code);
                Navigator.pop(sheetContext);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              onTap: () {
                final removed = _courses.removeAt(index);
                _favoriteCodes.remove(removed.code);
                if (removed.reminderOn) {
                  ReminderService.cancel(removed.code.hashCode);
                }
                setState(() {});
                Navigator.pop(sheetContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${removed.code} removed'),
                    action: SnackBarAction(
                      label: 'UNDO',
                      onPressed: () =>
                          setState(() => _courses.insert(index, removed)),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int enrolledCredits = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.credits);

    return Scaffold(
      appBar: AppBar(
        title: Text('Courses ($enrolledCredits cr)'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _courses.length,
        itemBuilder: (context, index) {
          final course = _courses[index];
          final isFav = _favoriteCodes.contains(course.code);
          final timeLabel = course.time.isNotEmpty ? ' · ${course.time}' : '';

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
              if (!course.enrolled) return true;
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Remove enrolled course?'),
                  content: Text('${course.code} is enrolled — remove anyway?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Keep'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Remove'),
                    ),
                  ],
                ),
              );
              return confirmed ?? false;
            },
            onDismissed: (_) {
              final removed = _courses.removeAt(index);
              if (removed.reminderOn) {
                ReminderService.cancel(removed.code.hashCode);
              }
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${removed.code} removed'),
                  action: SnackBarAction(
                    label: 'UNDO',
                    onPressed: () =>
                        setState(() => _courses.insert(index, removed)),
                  ),
                ),
              );
            },
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor:
                    course.enrolled ? Colors.green.shade100 : null,
                child: Icon(
                  course.enrolled ? Icons.check : course.icon,
                  color: course.enrolled ? Colors.green.shade800 : null,
                ),
              ),
              title: Text(course.title),
              subtitle: Text('${course.code} · ${course.day}$timeLabel'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      course.reminderOn
                          ? Icons.notifications_active
                          : Icons.notifications_none,
                      color: course.reminderOn
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    tooltip: course.reminderOn
                        ? 'Cancel reminder'
                        : 'Remind 15m before',
                    onPressed: () => _toggleReminder(index),
                  ),
                  IconButton(
                    icon: Icon(isFav ? Icons.star : Icons.star_border),
                    onPressed: () => _toggleFavorite(course.code),
                  ),
                ],
              ),
              onLongPress: () => _openMenu(context, index),
            ),
          );
        },
      ),
    );
  }
}
