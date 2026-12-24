import 'package:material_ui/material_ui.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; 

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final List<String> days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  late List<Course> _courses;

  String selectedDay = 'Monday';
  bool _isGrid = false;
  bool _favOnly = false;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses);
  }

  // Toggle favourite
  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  // Toggle enrolled status
  void _toggleEnrolled(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
  }

  // Add course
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

  // Remove course confirmation
  Future<void> _confirmRemove(Course course) async {
    final ok = await showDialog<bool>(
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

    if (ok == true) {
      setState(() => _courses.remove(course));
    }
  }

  // Clear all favourites (opens a full confirmation screen)
  Future<void> _clearFavourites() async {
    final yes = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ConfirmScreen(
          message: 'This will clear all favourites.',
        ),
      ),
    );

    if (yes == true) {
      setState(() {
        _courses = _courses
            .map((c) => c.copyWith(isFavorite: false))
            .toList();
      });
    }
  }

  // Open course detail page
  // true   -> remove the course
  // Course -> replace with the edited course
  // null   -> back pressed, nothing changes
  Future<void> _openCourseDetail(Course course) async {
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: course),
      ),
    );

    final i = _courses.indexOf(course);
    if (i == -1) return;

    if (result == true) {
      setState(() => _courses.removeAt(i));
    } else if (result is Course) {
      setState(() => _courses[i] = result);
    }
  }

    // Week 9 Step 6: menu that slides up from the bottom
  void _showCourseMenu(Course course) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min, // hug the content, don't fill the screen
          children: [
            ListTile(
              leading: const Icon(Icons.star),
              title: const Text('Toggle favourite'),
              onTap: () {
                _toggleFavorite(_courses.indexOf(course));
                Navigator.pop(sheetContext); // close the menu
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              onTap: () {
                setState(() => _courses.remove(course));
                Navigator.pop(sheetContext); // close the menu
              },
            ),
          ],
        ),
      ),
    );
  }

    DateTime _nextOccurrence(String day, String time) {
    const weekdays = {
      'Monday': DateTime.monday,
      'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday,
      'Thursday': DateTime.thursday,
      'Friday': DateTime.friday,
      'Saturday': DateTime.saturday,
      'Sunday': DateTime.sunday,
    };
    final now = DateTime.now();
    final target = weekdays[day] ?? now.weekday; // unknown day -> treat as today

    final start = time.split('–').first.trim(); // '09:00–10:30' -> '09:00'
    final parts = start.split(':');

    // how many days until that weekday (0 = today)
    final daysAhead = (target - now.weekday + 7) % 7;
    var when = DateTime(now.year, now.month, now.day + daysAhead,
        int.parse(parts[0]), int.parse(parts[1]));

    // today's class already started -> same day next week
    if (!when.isAfter(now)) when = when.add(const Duration(days: 7));
    return when;
  } 

  @override
  Widget build(BuildContext context) {
    // Calculate total credit hours
    int totalCh = 0;

    for (final c in _courses) {
      totalCh += c.creditHours;
    }

    // Calculate enrolled credit hours
    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    // Sort courses by day
    final dayOrder = {
      'Monday': 1,
      'Tuesday': 2,
      'Wednesday': 3,
      'Thursday': 4,
      'Friday': 5,
      'Saturday': 6,
      'Sunday': 7,
    };

    final courses = [..._courses];

    courses.sort(
      (a, b) => (dayOrder[a.day] ?? 99)
          .compareTo(dayOrder[b.day] ?? 99),
    );

    // Filter courses
    final shown = courses
        .where((c) => c.day == selectedDay)
        .where((c) => !_favOnly || c.isFavorite)
        .toList();

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Courses'),
          actions: [
            // Add course button
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Add course',
              onPressed: _addCourse,
            ),

            // Grid/List toggle
            IconButton(
              icon: _isGrid
                  ? const Icon(Icons.grid_on)
                  : const Icon(Icons.list),
              tooltip: 'Grid view',
              onPressed: () {
                setState(() => _isGrid = !_isGrid);
              },
            ),

            // Clear all favourites
            IconButton(
              icon: const Icon(Icons.star_border),
              tooltip: 'Clear all favourites',
              onPressed: _clearFavourites,
            ),
          ],

          bottom: TabBar(
            isScrollable: true,
            onTap: (index) {
              setState(() {
                selectedDay = days[index];
              });
            },
            tabs: const [
              Tab(text: 'Mon'),
              Tab(text: 'Tue'),
              Tab(text: 'Wed'),
              Tab(text: 'Thu'),
              Tab(text: 'Fri'),
            ],
          ),
        ),

        body: Column(
          children: [
            // Course summary card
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

            // Favourite filter
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilterChip(
                  label: const Text('★ Favourites'),
                  selected: _favOnly,
                  onSelected: (v) {
                    setState(() => _favOnly = v);
                  },
                ),
              ),
            ),

            // Course list or grid
            Expanded(
                            child: _courses.isEmpty
                              // Homework 2: nothing left at all
                              ? Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.school_outlined, size: 56),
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
                                  // courses exist, just none on this day
                                  ? const Center(
                                      child: Text('No classes! Alhamdulillah :)'),
                                    )
                                  : _isGrid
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
                              child: InkWell(
                                onTap: () => _openCourseDetail(course),
                                onLongPress: () => _confirmRemove(course),
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        course.enrolled
                                            ? Icons.check_circle
                                            : course.icon,
                                        size: 40,
                                        color: course.enrolled
                                            ? Colors.green
                                            : null,
                                      ),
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
                                      IconButton(
                                        icon: Icon(
                                          course.isFavorite
                                              ? Icons.star
                                              : Icons.star_border,
                                          color: course.isFavorite
                                              ? Colors.amber
                                              : null,
                                        ),
                                        onPressed: () => _toggleFavorite(
                                          _courses.indexOf(course),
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
                          onReorder: (oldIndex, newIndex) {
                            if (newIndex > oldIndex) newIndex--; // the famous fix
                            setState(() {
                              final moved = shown[oldIndex];
                              final rest = [...shown]..removeAt(oldIndex);
                              _courses.remove(moved);
                              // put it before the course now at newIndex,
                              // or after the last one if dropped at the end
                              final at = newIndex < rest.length
                                  ? _courses.indexOf(rest[newIndex])
                                  : _courses.indexOf(rest.last) + 1;
                              _courses.insert(at, moved);
                            });
                          },
                          itemBuilder: (context, index) {
                            final course = shown[index];

                                                        // Swipe to remove: list view only,
                            // Dismissible does not work well in the grid view.
                            return Dismissible(
                              key: ValueKey(course.code),
                              direction: DismissDirection.endToStart, // swipe right -> left only
                              background: Container(
                                color: Colors.red.shade400, // revealed behind the row
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 24),
                                child: const Icon(Icons.delete, color: Colors.white),
                              ),
                              // Step 3: ask first if the course is enrolled
                              confirmDismiss: (_) async {
                                if (!course.enrolled) return true;
                                return await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Remove enrolled course?'),
                                        content: Text(
                                            '${course.code} is enrolled, remove anyway?'),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx, false),
                                            child: const Text('Keep'),
                                          ),
                                          FilledButton(
                                            onPressed: () => Navigator.pop(ctx, true),
                                            child: const Text('Remove'),
                                          ),
                                        ],
                                      ),
                                    ) ??
                                    false; // tapped outside = Keep
                              },
                              // Step 4: remove, then offer UNDO
                                  onDismissed: (_) {
                                  final at = _courses.indexOf(course); // real position in _courses
                                  final removed = _courses.removeAt(at);
                                  setState(() {});
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                    content: Text('${removed.code} removed'),
                                    action: SnackBarAction(
                                      label: 'UNDO',
                                      onPressed: () => setState(() => _courses.insert(
                                          at.clamp(0, _courses.length), removed)),
                                    ),
                                  ));
                                },
                              // your original ListTile, unchanged
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Theme.of(context)
                                      .colorScheme.primaryContainer,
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
                                  '${course.name} · ${course.day}',
                                ),
                                // Favourite button
                                trailing: Row(                                  // <- UPDATE
                                  mainAxisSize: MainAxisSize.min,               // <- ADD
                                  children: [                                   // <- ADD
                                    IconButton(                                 // <- ADD
                                      icon: Icon(course.reminderOn
                                          ? Icons.notifications_active
                                          : Icons.notifications_none),
                                      onPressed: () async {                             // <- UPDATE
                                        if (course.reminderOn) {
                                          await ReminderService.cancel(course.code.hashCode);
                                        } else {
                                          final when = _nextOccurrence(course.day, course.time)
                                              .subtract(const Duration(minutes: 15));
                                          await ReminderService.schedule(
                                            course.code.hashCode,   // stable id per course
                                            course.code,
                                            '${course.name} starts in 15 minutes',
                                            when,
                                          );
                                        }
                                        setState(() => _courses[index] =
                                            _courses[index].copyWith(reminderOn: !course.reminderOn));
                                      },    // no behaviour yet   // <- ADD
                                    ),                                          // <- ADD
                                    // ... existing star IconButton stays here ...
                                  ],                                            // <- UPDATE
                                ),
                                // Open detail page
                                onTap: () => _openCourseDetail(course),
                                // Remove confirmation (Step 6 changes this to a menu)
                                  onLongPress: () => _showCourseMenu(course),
                                tileColor: index.isOdd
                                    ? Colors.black.withValues(alpha: 0.03)
                                    : null,
                                
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}