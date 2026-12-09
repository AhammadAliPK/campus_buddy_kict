import 'package:flutter/material.dart';

import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favorites_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late List<Course> _courses;

  bool _isGrid = false;
  bool _favoritesOnly = false;

  String _selectedDay = 'All days';

  static const List<String> _days = [
    'All days',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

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

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );

    if (!mounted || course == null) return;

    setState(() {
      _courses.add(course);
    });
  }

  Future<void> _openCourseDetail(int index) async {
    // Capture the original course before awaiting navigation.
    final originalCourse = _courses[index];

    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: originalCourse),
      ),
    );

    if (!mounted || result == null) return;

    final currentIndex = _courses.indexWhere(
      (course) => course.code == originalCourse.code,
    );

    if (currentIndex == -1) return;

    setState(() {
      if (result == true) {
        _courses.removeAt(currentIndex);
      } else if (result is Course) {
        _courses[currentIndex] = result;
      }
    });
  }

  Future<void> _confirmRemove(int index) async {
    final course = _courses[index];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove course?'),
        content: Text('Remove ${course.code} from your courses?'),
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

    if (!mounted || confirmed != true) return;

    final currentIndex = _courses.indexWhere(
      (item) => item.code == course.code,
    );

    if (currentIndex == -1) return;

    setState(() {
      _courses.removeAt(currentIndex);
    });
  }

  Future<void> _clearFavorites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ClearFavoritesScreen()),
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      _courses = _courses
          .map((course) => course.copyWith(isFavorite: false))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    num totalCh = 0;

    for (final course in _courses) {
      totalCh += course.creditHours;
    }

    final num enrolledCh = _courses
        .where((course) => course.enrolled)
        .fold<num>(0, (sum, course) => sum + course.creditHours);

    // Apply day and favourite filters while retaining original indexes.
    final shownIndices = _courses
        .asMap()
        .entries
        .where((entry) {
          final course = entry.value;

          final courseDays = course.day
              .split('&')
              .map((day) => day.trim())
              .toList();

          final matchesDay =
              _selectedDay == 'All days' || courseDays.contains(_selectedDay);

          final matchesFavorite = !_favoritesOnly || course.isFavorite;

          return matchesDay && matchesFavorite;
        })
        .map((entry) => entry.key)
        .toList();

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
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list),
            tooltip: 'Switch view',
            onPressed: () {
              setState(() {
                _isGrid = !_isGrid;
              });
            },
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

          // Day and favourite filters.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DropdownButton<String>(
                  value: _selectedDay,
                  items: _days.map((day) {
                    return DropdownMenuItem(value: day, child: Text(day));
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _selectedDay = value;
                    });
                  },
                ),
                FilterChip(
                  label: const Text('★ Favourites only'),
                  selected: _favoritesOnly,
                  onSelected: (value) {
                    setState(() {
                      _favoritesOnly = value;
                    });
                  },
                ),
                TextButton.icon(
                  onPressed: _clearFavorites,
                  icon: const Icon(Icons.clear_all),
                  label: const Text('Clear favourites'),
                ),
              ],
            ),
          ),

          Expanded(
            child: shownIndices.isEmpty
                ? const Center(child: Text('No courses match these filters.'))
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
                    itemCount: shownIndices.length,
                    itemBuilder: (context, index) {
                      final courseIndex = shownIndices[index];
                      final course = _courses[courseIndex];

                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _openCourseDetail(courseIndex),
                          onLongPress: () => _confirmRemove(courseIndex),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(
                                      course.enrolled
                                          ? Icons.check_circle
                                          : course.icon,
                                      size: 36,
                                      color: course.enrolled
                                          ? Colors.green
                                          : null,
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(
                                        course.isFavorite
                                            ? Icons.star
                                            : Icons.star_border,
                                        color: course.isFavorite
                                            ? Colors.amber
                                            : null,
                                      ),
                                      onPressed: () =>
                                          _toggleFavorite(courseIndex),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  course.code,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  course.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text('${course.creditHours} CH'),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shownIndices.length,
                    itemBuilder: (context, index) {
                      final courseIndex = shownIndices[index];
                      final course = _courses[courseIndex];

                      return ListTile(
                        tileColor: index.isOdd
                            ? Colors.black.withValues(alpha: 0.03)
                            : null,
                        leading: CircleAvatar(
                          backgroundColor: course.enrolled
                              ? Colors.green.shade100
                              : Theme.of(context).colorScheme.primaryContainer,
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
                        subtitle: Text(
                          '${course.name} · ${course.day} · '
                          '${course.creditHours} CH',
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            course.isFavorite ? Icons.star : Icons.star_border,
                            color: course.isFavorite ? Colors.amber : null,
                          ),
                          tooltip: 'Toggle favourite',
                          onPressed: () => _toggleFavorite(courseIndex),
                        ),
                        onTap: () => _openCourseDetail(courseIndex),
                        onLongPress: () => _confirmRemove(courseIndex),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
