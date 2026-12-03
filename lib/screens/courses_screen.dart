import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  late List<Course> _courses;

  // HW1: which day to show ('All' = every day)
  String _dayFilter = 'All';
  static const _filterDays = [
    'All', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'
  ];

  // HW3: show only starred courses?
  bool _favouritesOnly = false;

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses); // our own copy, safe to change
  }

  // The list on screen can be filtered, so a row's index no longer matches
  // its place in _courses. These methods take the Course itself and look up
  // its real position in _courses.
  void _toggleFavorite(Course course) {
    final i = _courses.indexOf(course);
    if (i == -1) return;
    setState(() {
      _courses[i] = course.copyWith(isFavorite: !course.isFavorite);
    });
  }

  void _toggleEnrolled(Course course) {
    final i = _courses.indexOf(course);
    if (i == -1) return;
    setState(() {
      _courses[i] = course.copyWith(enrolled: !course.enrolled);
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => const AddCourseDialog(),
    );
    if (course == null) return; // the user cancelled, so do nothing
    setState(() => _courses.add(course));
  }

  Future<void> _openDetail(Course course) async {
    final removed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );
    if (removed == true) {
      setState(() => _courses.remove(course));
    }
  }

  // HW2: long-press -> "Are you sure?" -> remove
  Future<void> _confirmRemove(Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove course?'),
        content: Text('Are you sure you want to remove ${course.code}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() => _courses.remove(course));
    }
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

    // HW1 + HW3: the filtered view. Same _courses, just fewer rows shown.
    final shown = _courses
        .where((c) => _dayFilter == 'All' || c.day == _dayFilter)
        .where((c) => !_favouritesOnly || c.isFavorite)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _addCourse,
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
          // HW1 + HW3: the filter chips
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                FilterChip(
                  label: const Text('★ Favourites only'),
                  selected: _favouritesOnly,
                  onSelected: (v) => setState(() => _favouritesOnly = v),
                ),
                const SizedBox(width: 8),
                for (final d in _filterDays) ...[
                  ChoiceChip(
                    label: Text(d == 'All' ? 'All days' : d.substring(0, 3)),
                    selected: _dayFilter == d,
                    onSelected: (_) => setState(() => _dayFilter = d),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Text(_favouritesOnly
                        ? 'No starred courses here yet'
                        : 'No classes! Alhamdulillah :)'),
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
                          );
                        },
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: shown.length,
                        itemBuilder: (context, index) {
                          final course = shown[index];
                          return ListTile(
                            tileColor: index.isOdd
                                ? Colors.black.withValues(alpha: 0.03)
                                : null,
                            // tap the round icon to enroll / un-enroll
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
                            subtitle: Text('${course.name} · ${course.day}'),
                            trailing: IconButton(
                              icon: Icon(
                                course.isFavorite
                                    ? Icons.star
                                    : Icons.star_border,
                                color:
                                    course.isFavorite ? Colors.amber : null,
                              ),
                              onPressed: () => _toggleFavorite(course),
                            ),
                            onTap: () => _openDetail(course),
                            onLongPress: () => _confirmRemove(course), // HW2
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}