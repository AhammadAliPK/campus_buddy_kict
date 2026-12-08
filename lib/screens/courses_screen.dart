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
  late List<Course> _courses;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses);
  }

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  Future<void> _clearAllFavorites() async {
    final confirm = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ConfirmClearScreen()),
    );

    if (confirm == true) {
      setState(() {
        _courses = _courses.map((c) => c.copyWith(isFavorite: false)).toList();
      });
    }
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
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );
    if (course == null) return;
    setState(() => _courses.add(course));
  }

  void _confirmDelete(Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Course'),
        content: Text('Are you sure you want to remove ${course.code}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _courses.removeWhere((c) => c.code == course.code);
      });
    }
  }

  bool _isGrid = false;
  String _selectedDay = 'All'; // State variable for day filtering
  bool _favoritesOnly = false;

  @override
  Widget build(BuildContext context) {
    int totalCh = 0;
    for (final c in _courses) {
      totalCh = totalCh + c.creditHours;
    }
    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    // Smart filtering to handle multi-day strings and favorite filters
    final shown = _courses.where((c) {
      if (_favoritesOnly && !c.isFavorite) return false;

      if (_selectedDay == 'All') return c.day != '';

      final dayUpper = c.day.toUpperCase();

      switch (_selectedDay) {
        case 'Mon':
          return dayUpper.contains('M'); // Matches 'M-W'
        case 'Tue':
          return dayUpper.startsWith('T') ||
              dayUpper.contains('TUE'); // Matches 'T-TH'
        case 'Wed':
          return dayUpper.contains('W'); // Matches 'M-W' and 'WED'
        case 'Thu':
          return dayUpper.contains('TH'); // Matches 'T-TH'
        case 'Fri':
          return dayUpper.contains('F'); // Matches 'FRI'
        default:
          return true;
      }
    }).toList();

    const days = ['All', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.star_half_outlined),
            tooltip: 'Clear All Favourites',
            onPressed: _clearAllFavorites,
          ),
          IconButton(icon: const Icon(Icons.add), onPressed: _addCourse),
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

          // Row of FilterChips for favorites and days
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: const Text('★'),
                    selected: _favoritesOnly,
                    onSelected: (selected) {
                      setState(() {
                        _favoritesOnly = selected;
                      });
                    },
                  ),
                ),
                // Day Filter Chips
                ...days.map((day) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: FilterChip(
                      label: Text(day),
                      selected: _selectedDay == day,
                      onSelected: (selected) {
                        setState(() {
                          _selectedDay = day;
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: _courses.isEmpty
                // Homework 2: every course removed -> offer to add one.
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
                    child: Text('No classes found! Alhamdulillah :)'),
                  )
                : _isGrid
                // Swipe-remove (Dismissible) is list-view only — it doesn't really work in a grid.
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
                      // ← NEW: Wrap Grid Card in GestureDetector to handle long-press deletion
                      return GestureDetector(
                        onLongPress: () => _confirmDelete(course),
                        child: Card(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(course.icon, size: 36),
                                  const SizedBox(height: 6),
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
                                  const SizedBox(height: 4),
                                  Text(
                                    '${course.day} · ${course.time}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.black54,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  )
                // In-class exercise: ReorderableListView instead of
                // ListView.builder — long-press and drag to reorder.
                //
                // Q: Does drag-to-reorder conflict with the long-press
                //    bottom sheet?
                // A: Yes — on a phone both start on the same long-press,
                //    so they compete in Flutter's gesture arena and only
                //    one can win: either the row starts dragging or the
                //    menu opens, never both.
                // Swipe-remove does not really fight it: Dismissible
                // listens for a HORIZONTAL drag, reordering for a
                // long-press then VERTICAL drag, so the two gestures are
                // told apart by direction.
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shown.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        // oldIndex/newIndex are positions in `shown`
                        // (the filtered list), so reorder that copy and
                        // write it back into the slots it came from in
                        // _courses. With no filter active this is
                        // exactly removeAt(oldIndex) + insert(newIndex).
                        final reordered = List.of(shown);
                        final moved = reordered.removeAt(oldIndex);
                        reordered.insert(newIndex, moved);
                        var k = 0;
                        for (var i = 0; i < _courses.length; i++) {
                          if (shown.contains(_courses[i])) {
                            _courses[i] = reordered[k++];
                          }
                        }
                      });
                    },
                    itemBuilder: (context, index) {
                      final course = shown[index];
                      // `index` is the position in `shown` (filtered);
                      // `real` is the course's position in _courses.
                      final real = _courses.indexOf(course);
                      return Dismissible(
                        key: ValueKey(course.code),
                        direction: DismissDirection
                            .endToStart, // swipe right -> left only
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
                              false; // dialog closed by tapping outside -> treat as "Keep"
                        },
                        onDismissed: (_) {
                          final removed = _courses.removeAt(
                            real,
                          ); // remember WHAT you removed
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${removed.code} removed'),
                              action: SnackBarAction(
                                label: 'UNDO',
                                // clamp: other rows may have gone since
                                onPressed: () => setState(
                                  () => _courses.insert(
                                    real.clamp(0, _courses.length),
                                    removed,
                                  ),
                                ),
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
                            '${course.name}\n${course.creditHours} CH - ${course.day} - ${course.time} - ${course.venue}\nInstructor: ${course.instructor ?? "TBA"}',
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            icon: Icon(
                              course.isFavorite
                                  ? Icons.star
                                  : Icons.star_border,
                              color: course.isFavorite ? Colors.amber : null,
                            ),
                            onPressed: () => _toggleFavorite(real),
                          ),
                          //onTap: () => _toggleEnrolled(index),
                          onTap: () async {
                            final result = await Navigator.push<Object?>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CourseDetailScreen(
                                  course: _courses[real],
                                  existingCodes: _courses
                                      .map((c) => c.code)
                                      .toList(),
                                ),
                              ),
                            );
                            if (!mounted) return;
                            if (result == true) {
                              setState(() => _courses.removeAt(real));
                            } else if (result is Course) {
                              setState(() => _courses[real] = result);
                            }
                          },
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
                                      _toggleFavorite(real);
                                      Navigator.pop(context); // close the menu
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.delete),
                                    title: const Text('Remove'),
                                    onTap: () {
                                      _courses.removeAt(real);
                                      setState(() {});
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
