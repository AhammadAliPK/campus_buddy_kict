import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';   // ← NEW
import 'package:campus_buddy_kict/screens/confirm_screen.dart';   // ← NEW
import 'package:campus_buddy_kict/services/reminder_service.dart';

/// Day name -> weekday number, used to sort the timetable.
const Map<String, int> _dayOrder = {
  'Monday': 1,
  'Tuesday': 2,
  'Wednesday': 3,
  'Thursday': 4,
  'Friday': 5,
  'Saturday': 6,
  'Sunday': 7,
  'Tue-Thu': 2,
  'Mon-Wed': 1,
};

/// Day name -> short name, used in the row subtitle ('Mon 09:00 · LT A').
const Map<String, String> _dayShort = {
  'Monday': 'Mon',
  'Tuesday': 'Tue',
  'Wednesday': 'Wed',
  'Thursday': 'Thu',
  'Friday': 'Fri',
  'Saturday': 'Sat',
  'Sunday': 'Sun',
  'Tue-Thu': 'Tue/Thu',
  'Mon-Wed': 'Mon/Wed',
};

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false; // -- NEW
  String? _selectedDay; // null = show every day
  bool _favOnly = false;   // ← NEW: true = show starred courses only

  List<Course> _courses = [];

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {        // ← NEW: Week 11 HW
    final courses = await NotesDb.instance.loadCourses();
    if (!mounted) return;
    setState(() => _courses = courses);
    // turn the saved bells back on
    await ReminderService.init();
    for (final c in courses) {
      if (c.reminderOn) await _scheduleBell(c);
    }
  }

  // Use this instead of setState when _courses changes: update the screen AND the database.
  void _change(void Function() edit) {       // ← NEW: Week 11 HW
    setState(edit);
    NotesDb.instance.saveCourses(_courses);
  }

  void _toggleFavorite(Course course) {     // ← was: int index
    final i = _courses.indexOf(course);     // ← NEW: find where this course is
    _change(() {
      _courses[i] =                         // ← index → i
          _courses[i].copyWith(isFavorite: !_courses[i].isFavorite);
    });
  }

  
  void _toggleEnrolled(Course course) {   // ← NEW: same shape as the star
    final i = _courses.indexOf(course);
    _change(() {
      _courses[i] = _courses[i].copyWith(enrolled: !_courses[i].enrolled);
    });
  }

  Future<void> _addCourse() async {        // ← CHANGED: was _openAddDialog
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => AddCourseDialog(                       // ← CHANGED: no const now
        existingCodes: _courses.map((c) => c.code).toList(),
      ),
    );
    if (course == null) return;   // the user cancelled, so do nothing
    _change(() => _courses.add(course));
  }

  
  Future<void> _removeCourse(Course course) async {   // ← NEW
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Are you sure?'),
        content: Text('Remove ${course.code}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),   // No = false
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),    // Yes = true
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (sure == true) {
      _change(() => _courses.remove(course));
    }
  }

  
  Future<void> _clearFavourites() async {            // ← NEW
    final sure = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ConfirmScreen()),
    );
    if (sure == true) {
      _change(() {
        _courses = _courses.map((c) => c.copyWith(isFavorite: false)).toList();
      });
    }
  }
  // Week 10 exercise: day can be 'Monday' or 'Tue-Thu', so split on '-'
  // and use the first 3 letters of each part.
  //   Monday 09:00, asked Monday 08:00    -> today 09:00
  //   Monday 09:00, asked Monday 10:00    -> next Monday 09:00
  //   Tue-Thu 14:00, asked Wednesday 12:00 -> Thursday 14:00
  DateTime _nextOccurrence(String day, String time) {
    const weekdays = {'Mon': DateTime.monday, 'Tue': DateTime.tuesday,
        'Wed': DateTime.wednesday, 'Thu': DateTime.thursday,
        'Fri': DateTime.friday, 'Sat': DateTime.saturday, 'Sun': DateTime.sunday};
    final classDays = day.split('-').map((d) => weekdays[d.substring(0, 3)]).toList();
    final now = DateTime.now();
    for (var i = 0; i <= 7; i++) {               // today .. same day next week
      final date = now.add(Duration(days: i));
      if (!classDays.contains(date.weekday)) continue;
      final when = DateTime(date.year, date.month, date.day,
          int.parse(time.substring(0, 2)), int.parse(time.substring(2, 4)));
      if (when.isAfter(now)) return when;
    }
    throw ArgumentError('Unknown day: $day');
  }
  Future<void> _scheduleBell(Course course) =>       // ← NEW: Week 11 HW
      ReminderService.schedule(
        course.code.hashCode,   // stable id per course
        course.code,
        '${course.name} starts in 15 minutes',
        _nextOccurrence(course.day, course.time)
            .subtract(const Duration(minutes: 15)),
      );

  @override
  Widget build(BuildContext context) {
    // Every day that actually has a class, in timetable order.
    final days = _courses.map((c) => c.day).toSet().toList()
      ..sort((a, b) => (_dayOrder[a] ?? 99).compareTo(_dayOrder[b] ?? 99));

    // 1. keep only the chosen day (all when nothing is chosen)
    final shown = _courses
        .where((c) => _selectedDay == null || c.day == _selectedDay)
        .where((c) => !_favOnly || c.isFavorite)   // ← NEW: favourites filter
        .toList();

    // 3. sort by day, then by start time
    shown.sort((a, b) {
      final byDay = (_dayOrder[a.day] ?? 99).compareTo(_dayOrder[b.day] ?? 99);
      return byDay != 0 ? byDay : a.time.compareTo(b.time);
    });

    int totalCh = 0;
    for (final c in shown) {
      totalCh = totalCh + c.creditHours;
    }

    
  final enrolledCh = _courses              // ← NEW
      .where((c) => c.enrolled)
      .fold<int>(0, (sum, c) => sum + c.creditHours);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(                                  // ← NEW: clear all stars
            icon: const Icon(Icons.clear_all),
            tooltip: 'Clear all favourites',
            onPressed: _clearFavourites,
          ),
          IconButton(                        // ← NEW: opens the Add popup
            icon: const Icon(Icons.add),
            onPressed: _addCourse,         // ← CHANGED: was _openAddDialog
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
                '${shown.length} courses · $totalCh credit hours\n'
                'Enrolled: $enrolledCh CH',   // ← NEW: the second line
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final day in ['All', ...days])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(day),
                      selected:
                          (_selectedDay ?? 'All') == day,
                      onSelected: (_) => setState(
                          () => _selectedDay = day == 'All' ? null : day),
                    ),
                  ),
                  FilterChip(                                  // ← NEW
                  label: const Text('★ favourites only'),
                  selected: _favOnly,
                  onSelected: (v) => setState(() => _favOnly = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: _courses.isEmpty                       // ← NEW: Week 9 homework empty state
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
                ? const Center(
                    child: Text('No classes! Alhamdulillah :)'),
                  )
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
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(course.icon, size: 40),
                                  const SizedBox(height: 8),
                                  Text(course.code,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  Text(
                                    course.name,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_dayShort[course.day]} ${course.time}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      )
                    // swipe-remove is in the list view only: Dismissible doesn't work well in a grid
                    : ReorderableListView.builder(   // ← CHANGED: Week 9 exercise
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: shown.length,
                        onReorderItem: (oldIndex, newIndex) {
                          setState(() {
                            final moved = _courses.removeAt(oldIndex);
                            _courses.insert(newIndex, moved);
                          });
                        },
                        itemBuilder: (context, index) {
                          final course = shown[index];
                          return Dismissible(                 // ← NEW: Week 9 swipe to remove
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
                                  false;
                            },
                            onDismissed: (_) {
                              final i = _courses.indexOf(course);   // shown is filtered, so find it in _courses
                              _change(() => _courses.removeAt(i));
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text('${course.code} removed'),
                                action: SnackBarAction(
                                  label: 'UNDO',
                                  onPressed: () => _change(() =>
                                      _courses.insert(i.clamp(0, _courses.length), course)),
                                ),
                              ));
                            },
                            child: ListTile(
                            tileColor: index.isOdd
                                ? Colors.black.withValues(alpha: 0.03)
                                : null,
                            leading: GestureDetector(           // ← NEW: tap the icon to enroll
                              onTap: () => _toggleEnrolled(course),
                              child: CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              child: Icon(
                                course.enrolled            // ← CHANGED: was course.icon
                                    ? Icons.check_circle
                                    : course.icon,
                                color: course.enrolled     // ← CHANGED
                                    ? Colors.green
                                    : Theme.of(context).colorScheme.onPrimaryContainer,
                              ),
                            ),
                            ),
                            title: Text(course.code),
                            subtitle: Text(
                              '${course.name}\n'
                              '${_dayShort[course.day]} ${course.time} · '
                              '${course.venue} · ${course.instructor ?? 'TBA'}',
                            ),
                            isThreeLine: true,
                            trailing: Row(                         // ← CHANGED: Week 10 bell + star
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(course.reminderOn
                                      ? Icons.notifications_active
                                      : Icons.notifications_none),
                                  onPressed: () async {
                                    if (course.time == 'TBA') {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('No class time yet')),
                                      );
                                      return;
                                    }
                                    if (course.reminderOn) {
                                      await ReminderService.cancel(course.code.hashCode);
                                    } else {
                                      if (!await ReminderService.allowed()) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                          content: Text('Notifications are off. Android: Settings -> Apps -> '
                                              'Campus Buddy KICT -> Notifications. iPhone: Settings -> '
                                              'Notifications -> Campus Buddy KICT'),
                                        ));
                                        return;
                                      }
                                      await _scheduleBell(course);
                                    }
                                    final i = _courses.indexOf(course);
                                    _change(() => _courses[i] =
                                        course.copyWith(reminderOn: !course.reminderOn));
                                  },
                                ),
                                IconButton(
                                  icon: Icon(
                                    course.isFavorite
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: course.isFavorite ? Colors.amber : null,
                                  ),
                                  onPressed: () => _toggleFavorite(course),
                                ),
                              ],
                            ),
                          onTap: () async {                        // ← CHANGED: opens the detail page
                            final result = await Navigator.push<Object>(   // ← CHANGED: bool → Object
                              context,
                              MaterialPageRoute(
                                builder: (_) => CourseDetailScreen(course: course),
                              ),
                            );
                            if (result == true) {                          // Remove pressed
                              _change(() => _courses.remove(course));
                            } else if (result is Course) {                 // ← NEW: Save pressed
                              final i = _courses.indexOf(course);
                              _change(() => _courses[i] = result);
                            }
                            // result == null → back pressed → nothing changes
                          },
                          onLongPress: () => showModalBottomSheet(     // ← CHANGED: Week 9 menu
                            context: context,
                            builder: (context) => SafeArea(
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                ListTile(
                                  leading: const Icon(Icons.star),
                                  title: const Text('Toggle favourite'),
                                  onTap: () {
                                    _toggleFavorite(course);
                                    Navigator.pop(context);
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.delete),
                                  title: const Text('Remove'),
                                  onTap: () {
                                    Navigator.pop(context);
                                    _removeCourse(course);
                                  },
                                ),
                              ]),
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
