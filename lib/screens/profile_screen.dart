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

  // Toggle favourite status.
  void _toggleFavorite(String code) {
    final index = _courses.indexWhere((course) => course.code == code);

    if (index == -1) return;

    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  // Add a course using the Week 5 dialog.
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

  // Open the course detail page.
  Future<void> _openCourseDetail(String code) async {
    final initialCourse = _courses.firstWhere((course) => course.code == code);

    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: initialCourse),
      ),
    );

    if (!mounted || result == null) return;

    final currentIndex = _courses.indexWhere((course) => course.code == code);

    if (currentIndex == -1) return;

    setState(() {
      if (result == true) {
        _courses.removeAt(currentIndex);
      } else if (result is Course) {
        _courses[currentIndex] = result;
      }
    });
  }

  // Remove a course and provide an UNDO action.
  void _removeWithUndo(String code) {
    final originalIndex = _courses.indexWhere((course) => course.code == code);

    if (originalIndex == -1) return;

    final removed = _courses.removeAt(originalIndex);

    setState(() {});

    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${removed.code} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            setState(() {
              final alreadyExists = _courses.any(
                (course) => course.code == removed.code,
              );

              if (!alreadyExists) {
                final safeIndex = originalIndex
                    .clamp(0, _courses.length)
                    .toInt();

                _courses.insert(safeIndex, removed);
              }
            });
          },
        ),
      ),
    );
  }

  // Step 6: Long-press menu.
  void _showCourseMenu(String code) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final courseExists = _courses.any((course) => course.code == code);

        if (!courseExists) {
          return const SizedBox.shrink();
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.star),
                title: const Text('Toggle favourite'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _toggleFavorite(code);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete),
                title: const Text('Remove'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _removeWithUndo(code);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // Step 3: Ask before removing an enrolled course.
  Future<bool> _confirmDismiss(Course course) async {
    if (!course.enrolled) {
      return true;
    }

    return await showDialog<bool>(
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
        ) ??
        false;
  }

  // In-class exercise: reorder the timetable.
  // Reordering is enabled only when the full unfiltered list is visible.
  void _reorderCourses(int oldIndex, int newIndex) {
    if (_selectedDay != 'All days' || _favoritesOnly) return;

    setState(() {
      final moved = _courses.removeAt(oldIndex);

      if (newIndex > oldIndex) {
        newIndex--;
      }

      _courses.insert(newIndex, moved);
    });
  }

  // Week 6 clear-favourites exercise.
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

  // Build one dismissible course row.
  Widget _buildCourseRow(int visibleIndex, int courseIndex, bool canReorder) {
    final course = _courses[courseIndex];

    return Dismissible(
      key: ValueKey(course.code),
      direction: DismissDirection.endToStart,

      background: Container(
        color: Colors.red.shade400,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete, color: Colors.white),
      ),

      confirmDismiss: (_) => _confirmDismiss(course),

      onDismissed: (_) {
        _removeWithUndo(course.code);
      },

      child: ListTile(
        tileColor: visibleIndex.isOdd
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
                : Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),

        title: Text(course.code),

        subtitle: Text(
          '${course.name} · ${course.day} · ${course.creditHours} CH',
        ),

        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                course.isFavorite ? Icons.star : Icons.star_border,
                color: course.isFavorite ? Colors.amber : null,
              ),
              tooltip: 'Toggle favourite',
              onPressed: () => _toggleFavorite(course.code),
            ),

            // Dedicated handle separates reorder from the menu gesture.
            if (canReorder)
              ReorderableDragStartListener(
                index: visibleIndex,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.drag_handle),
                ),
              ),
          ],
        ),

        onTap: () => _openCourseDetail(course.code),

        onLongPress: () => _showCourseMenu(course.code),
      ),
    );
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

    // Filter courses without losing their original indexes.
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

    final canReorder = _selectedDay == 'All days' && !_favoritesOnly;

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
            child: _courses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No courses — add one below'),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _addCourse,
                          icon: const Icon(Icons.add),
                          label: const Text('Add course'),
                        ),
                      ],
                    ),
                  )
                : shownIndices.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No courses match these filters.'),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedDay = 'All days';
                              _favoritesOnly = false;
                            });
                          },
                          child: const Text('Clear filters'),
                        ),
                        FilledButton.icon(
                          onPressed: _addCourse,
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
                    itemCount: shownIndices.length,
                    itemBuilder: (context, index) {
                      final courseIndex = shownIndices[index];
                      final course = _courses[courseIndex];

                      return Card(
                        key: ValueKey(course.code),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _openCourseDetail(course.code),
                          onLongPress: () => _showCourseMenu(course.code),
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
                                      size: 32,
                                      color: course.enrolled
                                          ? Colors.green
                                          : null,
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
                                          _toggleFavorite(course.code),
                                    ),
                                  ],
                                ),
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
                : canReorder
                ? ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    buildDefaultDragHandles: false,
                    itemCount: shownIndices.length,
                    onReorder: _reorderCourses,
                    itemBuilder: (context, index) {
                      final courseIndex = shownIndices[index];

                      return _buildCourseRow(index, courseIndex, true);
                    },
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shownIndices.length,
                    itemBuilder: (context, index) {
                      final courseIndex = shownIndices[index];

                      return _buildCourseRow(index, courseIndex, false);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
