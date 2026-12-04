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
  bool _showFavoritesOnly = false;
  late List<Course> _courses; 

  @override
  void initState() { 
    super.initState();
    _courses = List.of(sampleCourses);
  }

  void _toggleFavorite(Course course) {
    setState(() {
      final index = _courses.indexOf(course);
      if (index != -1) {
        _courses[index] = _courses[index].copyWith(
          isFavorite: !_courses[index].isFavorite,
        );
      }
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => AddCourseDialog(),
    );
    if (course == null) return; 
    setState(() => _courses.add(course));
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
        
    final shownCourses = _showFavoritesOnly
        ? _courses.where((c) => c.isFavorite).toList()
        : _courses;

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
                '${_courses.length} courses - $totalCh credit hours\nEnrolled: $enrolledCh CH',
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('★ Favourites only'),
                selected: _showFavoritesOnly,
                onSelected: (bool selected) {
                  setState(() {
                    _showFavoritesOnly = selected;
                  });
                },
              ),
            ),
          ),
          Expanded(
            child: _isGrid
                ? GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.2,
                    ),
                    itemCount: shownCourses.length, 
                    itemBuilder: (context, index) {
                      final course = shownCourses[index]; 
                      return Card(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(course.icon, size: 40),
                              const SizedBox(height: 8),
                              Text(course.code, style: const TextStyle(fontWeight: FontWeight.bold)),
                              Text(course.name, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      );
                    },
                  )
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false, // Fixes the long-press conflict
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: shownCourses.length, 
                    onReorder: (oldIndex, newIndex) {
                      setState(() {
                        if (newIndex > oldIndex) {
                          newIndex -= 1;
                        }
                        final moved = _courses.removeAt(oldIndex);
                        _courses.insert(newIndex, moved);
                      });
                    },
                    itemBuilder: (context, index) {
                      final course = shownCourses[index]; 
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
                          return await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Remove enrolled course?'),
                              content: Text('${course.code} is enrolled - remove anyway?'),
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
                          ) ?? false; 
                        },
                        onDismissed: (_) {
                          final actualIndex = _courses.indexOf(course);
                          if (actualIndex != -1) {
                            final removed = _courses.removeAt(actualIndex);
                            setState(() {});
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${removed.code} removed'),
                                action: SnackBarAction(
                                  label: 'UNDO',
                                  onPressed: () => setState(() => _courses.insert(actualIndex, removed)),
                                ),
                              ),
                            );
                          }
                        },
                        child: ListTile(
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
                                      _toggleFavorite(course);
                                      Navigator.pop(context); 
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.delete),
                                    title: const Text('Remove'),
                                    onTap: () {
                                      setState(() => _courses.remove(course));
                                      Navigator.pop(context); 
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          onTap: () async {
                            final result = await Navigator.push<Object>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CourseDetailScreen(course: course),
                              ),
                            );
                            if (result == true) {
                              setState(() => _courses.remove(course));
                            } else if (result is Course) {
                              setState(() {
                                final idx = _courses.indexOf(course);
                                if (idx != -1) {
                                  _courses[idx] = result; 
                                }
                              });
                            }
                          },
                          tileColor: index.isOdd ? Colors.black.withValues(alpha: 0.03) : null,
                          leading: CircleAvatar(
                            backgroundColor: course.enrolled
                                ? Colors.green.withValues(alpha: 0.2)
                                : Theme.of(context).colorScheme.primaryContainer,
                            child: course.enrolled
                                ? const Icon(Icons.check, color: Colors.green)
                                : Icon(course.icon, color: Theme.of(context).colorScheme.onPrimaryContainer),
                          ),
                          title: Text(course.code),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${course.day.substring(0, 3)} ${course.time} · ${course.venue}'),
                              Text(course.instructor ?? 'TBA'),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  course.isFavorite ? Icons.star : Icons.star_border,
                                  color: course.isFavorite ? Colors.amber : null,
                                ),
                                onPressed: () => _toggleFavorite(course),
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                child: const Padding(
                                  padding: EdgeInsets.only(left: 8.0),
                                  child: Icon(Icons.drag_handle, color: Colors.grey),
                                ),
                              ),
                            ],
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