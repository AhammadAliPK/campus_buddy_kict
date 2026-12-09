import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late List<Course> _courses;

  bool _isGrid = false;
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();

    // Make an editable copy of the original course list.
    _courses = List.of(sampleCourses);
  }

  // Toggle favourite status.
  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  // Toggle course enrollment.
  void _toggleEnrolled(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
  }

  // Open the Add Course dialog and receive its result.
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

  // Confirm before removing a course.
  Future<void> _confirmRemove(int index) async {
    final course = _courses[index];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove course?'),
        content: Text('Are you sure you want to remove ${course.code}?'),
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

    setState(() {
      _courses.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Calculate total credit hours.
    num totalCh = 0;

    for (final course in _courses) {
      totalCh += course.creditHours;
    }

    // Calculate enrolled credit hours.
    // Use num because Usrah carries 0.5 credit hours.
    final num enrolledCh = _courses
        .where((course) => course.enrolled)
        .fold<num>(0, (sum, course) => sum + course.creditHours);

    // Preserve the Week 4 Monday filter.
    const selectedDay = 'Monday';

    // Apply both the day filter and favourite filter.
    // Keep original indexes so actions update the correct course.
    final shownIndices = _courses
        .asMap()
        .entries
        .where((entry) {
          final course = entry.value;

          final matchesDay = course.day
              .split('&')
              .map((day) => day.trim())
              .contains(selectedDay);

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
          // Course summary card.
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

          // Favourite-only filter.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('★ favourites only'),
                selected: _favoritesOnly,
                onSelected: (selected) {
                  setState(() {
                    _favoritesOnly = selected;
                  });
                },
              ),
            ),
          ),

          // Display the filtered courses.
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
                          onTap: () => _toggleEnrolled(courseIndex),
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
                                      tooltip: 'Toggle favourite',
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

                        // Green tick when enrolled.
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

                        subtitle: Text('${course.name} · ${course.day}'),

                        // Favourite star.
                        trailing: IconButton(
                          icon: Icon(
                            course.isFavorite ? Icons.star : Icons.star_border,
                            color: course.isFavorite ? Colors.amber : null,
                          ),
                          tooltip: 'Toggle favourite',
                          onPressed: () => _toggleFavorite(courseIndex),
                        ),

                        // Tap to enroll or unenroll.
                        onTap: () => _toggleEnrolled(courseIndex),

                        // Long press to remove.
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
