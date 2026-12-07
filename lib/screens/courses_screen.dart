import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/confirm_clear_screen.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/data/sample_courses.dart';
import 'package:campus_buddy_kict/models/course.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _showGrid = false;

  late List<Course> _courses;

  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

  String? _selectedDay; //null means "All"

  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses);
  }

  void _toggleFavorite(Course course) {
    final i = _courses.indexWhere((c) => c.code == course.code);
    if (i == -1) return;
    setState(() {
      _courses[i] =
          _courses[i].copyWith(isFavorite: !_courses[i].isFavorite);
    });
  }

  void _toggleEnrolled(Course course) {
    final i = _courses.indexWhere((c) => c.code == course.code);
    if (i == -1) return;
    setState(() {
      _courses[i] =
          _courses[i].copyWith(enrolled: !_courses[i].enrolled);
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

  Future<void> _confirmRemove(Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove ${course.code}?'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(
        () => _courses.removeWhere((c) => c.code == course.code),
      );
    }
  }

  List<Course> get _visibleCourses {
    final day = _selectedDay;

    var list = day == null
        ? List<Course>.of(_courses)
        : _courses.where((course) => course.day == day).toList();
    if (_favoritesOnly) {
      list = list.where((course) => course.isFavorite).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    var totalCh = 0;
    for (final c in _courses) {
      totalCh += c.creditHours;
    }
    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Timetable'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _addCourse,
          ),
          IconButton(
            tooltip: _showGrid ? 'Show List' : 'Show Grid',
            icon: Icon(_showGrid ? Icons.list : Icons.grid_view),
            onPressed: () {
              setState(() {
                _showGrid = !_showGrid;
              });
            },
          ),
          IconButton(
            tooltip: 'Clear favourites',
            icon: const Icon(Icons.star_outline),
            onPressed: () async {
              final yes = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const ConfirmClearScreen()),
              );
              if (yes == true) {
                setState(() {
                  _courses = [for (final c in _courses) c.copyWith(isFavorite: false)];
                });
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${_courses.length} courses · $totalCh credit hours\n'
                  'Enrolled: $enrolledCh CH',
                ),
              ),
            ),
          ),
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _days.length + 1,
              itemBuilder: (context, index) {
                final day = index == 0 ? 'All' : _days[index - 1];
                final selected = day == 'All'
                    ? _selectedDay == null
                    : _selectedDay == day;

                return ChoiceChip(
                  label: Text(day),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _selectedDay = day == 'All' ? null : day;
                    });
                  },
                );
              },
              separatorBuilder: (_, _) => const SizedBox(width: 8),
            ),
          ),
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('★ favourites only'),
                selected: _favoritesOnly,
                onSelected: (v) => setState(() => _favoritesOnly = v),
              ),
            ),
          ),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_visibleCourses.isEmpty) {
      return const Center(child: Text('No classes on this day'));
    }

    return _showGrid ? _buildGrid() : _buildList();
  }

  Widget _buildList() {
    final courses = _visibleCourses;

    // Note: Dismissible swipe-remove is kept in the list view only —
    // it does not work well in the grid view.
    // Exercise answer: drag-to-reorder (ReorderableListView) conflicts with the
    // long-press bottom sheet because both listen for the same long-press gesture.
    return ListView.builder(
      itemCount: courses.length,
      itemBuilder: (context, index) {
        final course = courses[index];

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
                    content:
                        Text('${course.code} is enrolled — remove anyway?'),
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
                false; // dialog closed by tapping outside -> treat as "Keep"
          },
          onDismissed: (_) {
            final removed = course;
            final actualIndex =
                _courses.indexWhere((c) => c.code == course.code);
            if (actualIndex != -1) {
              _courses.removeAt(actualIndex);
            }
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('${removed.code} removed'),
              action: SnackBarAction(
                label: 'UNDO',
                onPressed: () => setState(() => _courses.insert(
                    actualIndex.clamp(0, _courses.length), removed)),
              ),
            ));
          },
          child: ListTile(
            leading: Icon(
              course.enrolled ? Icons.check_circle : course.icon,
              color: course.enrolled
                  ? Colors.green
                  : Theme.of(context).colorScheme.primary,
            ),
            title: Text(course.code),
            subtitle: Text(
              '${course.name} · ${course.day} · ${course.lecturer}',
            ),
            trailing: IconButton(
              icon: Icon(
                course.isFavorite ? Icons.star : Icons.star_border,
                color: course.isFavorite ? Colors.amber : null,
              ),
              onPressed: () => _toggleFavorite(course),
            ),
            onTap: () async {
              final tapped = course;
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CourseDetailScreen(course: tapped),
                ),
              );
              if (result == true) {
                setState(
                    () => _courses.removeWhere((c) => c.code == tapped.code));
              } else if (result is Course) {
                final i = _courses.indexWhere((c) => c.code == tapped.code);
                if (i != -1) setState(() => _courses[i] = result);
              }
            },
            onLongPress: () => showModalBottomSheet(
              context: context,
              builder: (context) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ListTile(
                    leading: const Icon(Icons.star),
                    title: const Text('Toggle favourite'),
                    onTap: () {
                      _toggleFavorite(course);
                      Navigator.pop(context); // close the menu
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.delete),
                    title: const Text('Remove'),
                    onTap: () {
                      final i =
                          _courses.indexWhere((c) => c.code == course.code);
                      if (i != -1) {
                        _courses.removeAt(i);
                        setState(() {});
                      }
                      Navigator.pop(context); // close the menu
                    },
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGrid() {
    final courses = _visibleCourses;

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.85,
      ),
      itemCount: courses.length,
      itemBuilder: (context, index) {
        final course = courses[index];

        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () async {
              final tapped = course;
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CourseDetailScreen(course: tapped),
                ),
              );
              if (result == true) {
                setState(() => _courses.removeWhere((c) => c.code == tapped.code));
              } else if (result is Course) {
                final i = _courses.indexWhere((c) => c.code == tapped.code);
                if (i != -1) setState(() => _courses[i] = result);
              }
            },
            onLongPress: () => _confirmRemove(course),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        course.enrolled
                            ? Icons.check_circle
                            : course.icon,
                        color: course.enrolled
                            ? Colors.green
                            : Theme.of(context).colorScheme.primary,
                      ),
                      const Spacer(),
                      IconButton(
                        iconSize: 20,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          course.isFavorite
                              ? Icons.star
                              : Icons.star_border,
                        ),
                        color:
                            course.isFavorite ? Colors.amber : null,
                        onPressed: () => _toggleFavorite(course),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    course.code,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    course.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  Text(course.day),
                  Text(course.time),
                  Text(course.lecturer),
                  Text('${course.creditHours} CH'),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
