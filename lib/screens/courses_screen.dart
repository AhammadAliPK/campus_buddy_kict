import 'package:campus_buddy_kict/screens/course_detail.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/clear_favourite.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  bool _showFavouritesOnly = false;

  late List<Course> _courses = List.of(sampleCourses);

  String _selectedDay = 'All';

  final List<String> _days = ['All', 'M-W', 'T-TH', 'FRI'];

  // Filter and sort courses
  List<Course> get _filteredCourses {
    final dayValues = {'M-W': 1, 'T-TH': 2, 'FRI': 5};

    final result = _courses.where((course) {
      final matchesDay = _selectedDay == 'All' || course.day == _selectedDay;

      final matchesFavourite = !_showFavouritesOnly || course.isFavourite;

      return matchesDay && matchesFavourite;
    }).toList();

    result.sort(
      (a, b) => (dayValues[a.day] ?? 8).compareTo(dayValues[b.day] ?? 8),
    );

    return result;
  }

  // Toggle favourite
  void _toggleFavorite(Course course) {
    final index = _courses.indexWhere((c) => c.code == course.code);

    if (index == -1) return;

    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavourite: !_courses[index].isFavourite,
      );
    });
  }

  // Toggle enrolled
  void _toggleEnrolled(Course course) {
    final index = _courses.indexWhere((c) => c.code == course.code);

    if (index == -1) return;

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
      builder: (context) =>
          AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );

    if (!mounted || course == null) return;

    setState(() {
      _courses.add(course);
    });
  }

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses);
  }

  Future<void> _confirmClearFavourites(BuildContext context) async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ClearFavouritesConfirmScreen()),
    );

    if (!mounted) return;

    if (confirmed == true) {
      setState(() {
        _courses = _courses.map((course) {
          return course.copyWith(isFavourite: false);
        }).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses = _filteredCourses;

    final totalCh = _courses.fold<int>(0, (sum, c) => sum + c.creditHours);

    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            onPressed: () => _confirmClearFavourites(context),
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear All Favourites',
          ),

          IconButton(
            onPressed: _addCourse,
            icon: const Icon(Icons.add),
            tooltip: 'Add course',
          ),
          IconButton(
            icon: Icon(_isGrid ? Icons.grid_on : Icons.list),
            tooltip: 'Change view',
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
          // Course summary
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

          // Day filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              children: _days.map((day) {
                return ChoiceChip(
                  label: Text(day),
                  selected: _selectedDay == day,
                  onSelected: (selected) {
                    setState(() {
                      _selectedDay = day;
                    });
                  },
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 8),

          // Favourites filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                avatar: const Icon(Icons.star, color: Colors.amber, size: 18),
                label: const Text('Favourites only'),
                selected: _showFavouritesOnly,
                onSelected: (value) {
                  setState(() {
                    _showFavouritesOnly = value;
                  });
                },
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Course list or grid
          Expanded(
            child: courses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.menu_book,
                          size: 60,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No courses - add one below',
                          style: TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _addCourse,
                          icon: const Icon(Icons.add),
                          label: const Text('Add course'),
                        ),
                      ],
                    ),
                  )
                : courses.isEmpty
                ? const Center(child: Text('No courses found!'))
                : _isGrid
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemCount: courses.length,
                    itemBuilder: (context, index) {
                      final course = courses[index];

                      return Card(
                        child: InkWell(
                          onTap: () => _toggleEnrolled(course),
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
                                Icon(
                                  course.isFavourite
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: course.isFavourite
                                      ? Colors.amber
                                      : null,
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
                    itemCount: courses.length,
                    itemBuilder: (context, index) {
                      final course = courses[index];

                      return Dismissible(
                        key: ValueKey(course.code),
                        direction: DismissDirection
                            .endToStart, // swipe right -> left only
                        background: Container(
                          color: Colors.red.shade400,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),

                        confirmDismiss: (_) async {
                          if (!course.enrolled) {
                            return true; // not enrolled -> just remove it
                          }
                          return await showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Remove enrolled course?'),
                                  content: Text(
                                    '${course.code} is enrolled - remove anyway?',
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
                          final index = _courses.indexWhere(
                            (c) => c.code == course.code,
                          );

                          if (index == -1) return;

                          final removed = _courses.removeAt(index);

                          setState(() {});

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${removed.code} removed'),
                              action: SnackBarAction(
                                label: 'UNDO',
                                onPressed: () => setState(
                                  () => _courses.insert(index, removed),
                                ),
                              ),
                            ),
                          );
                        },

                        child: ListTile(
                          leading: IconButton(
                            onPressed: () => _toggleEnrolled(course),
                            icon: CircleAvatar(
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

                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,

                          subtitle: Text('${course.name} · ${course.day}'),

                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  course.isFavourite
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: course.isFavourite
                                      ? Colors.amber
                                      : null,
                                ),
                                onPressed: () => _toggleFavorite(course),
                              ),

                              PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert),
                                onSelected: (value) {
                                  if (value == "remove") {
                                    final actualIndex = _courses.indexWhere(
                                      (c) => c.code == course.code,
                                    );

                                    if (actualIndex != -1) {
                                      setState(() {
                                        _courses.removeAt(actualIndex);
                                      });
                                    }
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: "remove",
                                    child: Text('Remove'),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CourseDetailScreen(
                                  course: course,
                                  existingCodes: _courses
                                      .map((c) => c.code)
                                      .toList(),
                                ),
                              ),
                            );

                            if (!mounted || result == null) return;

                            setState(() {
                              if (result is Course) {
                                // Update the existing course.
                                final index = _courses.indexWhere(
                                  (c) => c.code == course.code,
                                );

                                if (index != -1) {
                                  _courses[index] = result;
                                }
                              } else if (result == true) {
                                // Remove the course.
                                _courses.removeWhere(
                                  (c) => c.code == course.code,
                                );
                              }
                            });
                          },
                        ),
                      );
                    },
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final moved = _courses.removeAt(oldIndex);
                        _courses.insert(newIndex, moved);
                      });
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
