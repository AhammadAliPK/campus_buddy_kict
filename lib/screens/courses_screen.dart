import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'clear_favourites_screen.dart';
import 'course_detail_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import '../utils/class_schedule.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  bool _favoritesOnly = false;
  String _selectedDay = 'All';

  late List<Course> _courses;

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    await ReminderService.init();

    await NotesDb.instance.seedCourses(sampleCourses);

    final courses = await NotesDb.instance.getCourses();

    // Restore reminders for courses that have reminders enabled.
    for (final course in courses) {
      if (course.reminderOn) {
        final when = nextOccurrence(course.day, course.time)
            .subtract(const Duration(minutes: 15));

        await ReminderService.schedule(
          course.code.hashCode,
          course.code,
          '${course.name} starts in 15 minutes',
          when,
        );
      }
    }

    if (!mounted) return;

    setState(() {
      _courses = courses;
      _loading = false;
    });
  }

  Future<void> _toggleFavorite(Course course) async {
    final index = _courses.indexWhere(
          (c) => c.code == course.code,
    );

    if (index == -1) return;

    final updatedCourse = _courses[index].copyWith(
      isFavorite: !_courses[index].isFavorite,
    );

    await NotesDb.instance.updateCourse(updatedCourse);

    if (!mounted) return;

    setState(() {
      _courses[index] = updatedCourse;
    });
  }

  Future<void> _clearAllFavourites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const ClearFavouritesScreen(),
      ),
    );

    if (!mounted || confirmed != true) return;

    for (int i = 0; i < _courses.length; i++) {
      final updatedCourse = _courses[i].copyWith(
        isFavorite: false,
      );

      await NotesDb.instance.updateCourse(updatedCourse);
      _courses[i] = updatedCourse;
    }

    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All favourites cleared successfully!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _toggleEnroll(Course course) async {
    final index = _courses.indexWhere(
          (c) => c.code == course.code,
    );

    if (index == -1) return;

    final updatedCourse = _courses[index].copyWith(
      enrolled: !_courses[index].enrolled,
    );

    await NotesDb.instance.updateCourse(updatedCourse);

    if (!mounted) return;

    setState(() {
      _courses[index] = updatedCourse;
    });
  }



Future<void> _openCourseDetail(Course course) async {
  final result = await Navigator.push<Object?>(
    context,
    MaterialPageRoute(
      builder: (context) => CourseDetailScreen(course: course),
    ),
  );

  if (!mounted) return;

  // Remove Course
  if (result == true) {
    final index = _courses.indexOf(course);

    if (index != -1) {
      await NotesDb.instance.deleteCourse(course.code);

      if (!mounted) return;

      setState(() {
        _courses.removeAt(index);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${course.code} removed successfully'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // Edit Course
  else if (result is Course) {
    final index = _courses.indexOf(course);

    if (index != -1) {
      await NotesDb.instance.updateCourse(result);

      if (!mounted) return;

      setState(() {
        _courses[index] = result;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${result.code} updated successfully!'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}

Future<void> _removeCourse(Course course) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Remove Course'),
      content: Text(
        'Are you sure you want to remove ${course.code}?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text(
            'Remove',
            style: TextStyle(color: Colors.red),
          ),
        ),
      ],
    ),
  );

  if (!mounted || confirm != true) return;

  await NotesDb.instance.deleteCourse(course.code);

  if (!mounted) return;

  setState(() {
    _courses.removeWhere((c) => c.code == course.code);
  });

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('${course.code} removed successfully!'),
    ),
  );
}

Future<void> _openAddDialog() async {
  final newCourse = await showDialog<Course>(
    context: context,
    builder: (_) => AddCourseDialog(
      existingCodes: _courses.map((c) => c.code).toList(),
    ),
  );

  if (!mounted || newCourse == null) return;

  final isDuplicate = _courses.any(
    (course) =>
        course.code.replaceAll(' ', '').toUpperCase() ==
        newCourse.code.replaceAll(' ', '').toUpperCase(),
  );

  if (isDuplicate) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Course code already exists!'),
        backgroundColor: Colors.red,
      ),
    );
    return;
  }

  await NotesDb.instance.insertCourse(newCourse);

  if (!mounted) return;

  setState(() {
    _courses.add(newCourse);
  });

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('${newCourse.code} added successfully!'),
    ),
  );
}

  // Test examples:
// Monday 09:00, asked Monday 08:00 -> today 09:00
// Monday 09:00, asked Monday 10:00 -> next Monday 09:00
// Thursday 14:00, asked Tuesday 10:00 -> Thursday 14:00

@override
Widget build(BuildContext context) {
    int totalCh = 0;

    for (final course in _courses) {
      totalCh += course.creditHours;
    }

    final shown = _courses.where((course) {
      final matchesFavorite = !_favoritesOnly || course.isFavorite;

      final matchesDay = _selectedDay == 'All' ||
          course.day.split(' & ').contains(_selectedDay);

      return matchesFavorite && matchesDay;
    }).toList();

    final enrolledCreditHours = _courses
        .where((course) => course.enrolled)
        .fold<int>(0, (total, course) => total + course.creditHours);

    
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        scrolledUnderElevation: 0,
        actions: [
          // Clear All Favourites
          IconButton(
            icon: const Icon(Icons.star_outline),
            tooltip: 'Clear All Favourites',
            onPressed: _clearAllFavourites,
          ),

          // Add Course
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add course',
            onPressed: _openAddDialog,
          ),

          // Grid / List View
          IconButton(
            icon: Icon(_isGrid ? Icons.view_list : Icons.grid_on),
            tooltip: _isGrid ? 'List view' : 'Grid view',
            onPressed: () {
              setState(() {
                _isGrid = !_isGrid;
              });
            },
          ),
        ],
      ),


      body: _loading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : Column(
        children: [
    Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_courses.length} courses · $totalCh credit hours',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Enrolled Credit Hours: $enrolledCreditHours',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
          ],
        ),
      ),
    ),
    
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      child: Row(
        children: [
          'All',
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
        ].map((day) {
          final isSelected = _selectedDay == day;

          final label = day == 'All'
              ? 'All'
              : day.substring(0, 3);

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(label),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedDay = day;
                });
              },
            ),
          );
        }).toList(),
      ),
    ),

    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FilterChip(
          label: const Text('Favourites Only'),
          avatar: const Icon(Icons.star, size: 18),
          selected: _favoritesOnly,
          onSelected: (selected) {
            setState(() {
              _favoritesOnly = selected;
            });
          },
        ),
      ),
    ),

Expanded(
  child: shown.isEmpty
    ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.menu_book_outlined,
              size: 56,
              color: Colors.grey,
            ),
            const SizedBox(height: 12),
            const Text(
              'No courses — add one below',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _openAddDialog,
              icon: const Icon(Icons.add),
              label: const Text('Add Course'),
            ),
          ],
        ),
      )
      : _isGrid
      ? GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.2,
          ),
          itemCount: shown.length,
          itemBuilder: (context, index) {
            final course = shown[index];

            return Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _openCourseDetail(course),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(course.icon, size: 36),
                    const SizedBox(height: 8),
                    Text(
                      course.code,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        course.name,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        )
      : ReorderableListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: shown.length,
          itemBuilder: (context, index) {
            final course = shown[index];

            // Dismissible is used only in the list view, not in the grid view.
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
  if (!course.enrolled) {
    return true;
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

  onDismissed: (_) async {
  final removedCourse = course;
  final removedIndex = _courses.indexWhere(
  (c) => c.code == course.code,
  );

  await NotesDb.instance.deleteCourse(course.code);

  if (!mounted) return;

  setState(() {
  _courses.removeWhere((c) => c.code == course.code);
  });

  ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(
  content: Text('${removedCourse.code} removed'),
  action: SnackBarAction(
  label: 'UNDO',
  onPressed: () async {
  await NotesDb.instance.insertCourse(removedCourse);

  if (!mounted) return;

  setState(() {
  final insertIndex = removedIndex.clamp(0, _courses.length);
  _courses.insert(insertIndex, removedCourse);
  });
  },
  ),
  ),
  );
  },

  child: ListTile(
              tileColor: index.isOdd
                  ? Colors.black.withValues(alpha: 0.03)
                  : null,
              leading: CircleAvatar(
                backgroundColor:
                    Theme.of(context).colorScheme.primaryContainer,
                child: Icon(
                  course.enrolled
                      ? Icons.check_circle
                      : course.icon,
                  color: course.enrolled
                      ? Colors.green
                      : Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
              
              title: Text(course.code),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${course.name} · ${course.creditHours} CH'),
                  Text('${course.day} ${course.time} · ${course.venue}'),
                  Text('Lecturer: ${course.instructor ?? 'TBA'}'),
                ],
              ),

              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      course.reminderOn
                          ? Icons.notifications_active
                          : Icons.notifications_none,
                    ),
                    onPressed: () async {
                      final updatedCourse = course.copyWith(
                        reminderOn: !course.reminderOn,
                      );

                      if (updatedCourse.reminderOn) {
                        final when = nextOccurrence(course.day, course.time)
                            .subtract(const Duration(minutes: 15));

                        await ReminderService.schedule(
                          course.code.hashCode,
                          course.code,
                          '${course.name} starts in 15 minutes',
                          when,
                        );
                      } else {
                        await ReminderService.cancel(course.code.hashCode);
                      }

                      await NotesDb.instance.updateCourse(updatedCourse);

                      if (!mounted) return;

                      setState(() {
                        final courseIndex = _courses.indexWhere(
                              (c) => c.code == course.code,
                        );

                        if (courseIndex != -1) {
                          _courses[courseIndex] = updatedCourse;
                        }
                      });
                    },
                  ),
                  IconButton(
                    icon: Icon(
                      course.enrolled
                          ? Icons.check_circle
                          : Icons.check_circle_outline,
                      color: course.enrolled ? Colors.green : Colors.grey,
                    ),
                    tooltip: course.enrolled ? 'Unenroll' : 'Enroll',
                    onPressed: () => _toggleEnroll(course),
                  ),
                  IconButton(
                    icon: Icon(
                      course.isFavorite ? Icons.star : Icons.star_border,
                      color: course.isFavorite ? Colors.amber : Colors.grey,
                    ),
                    tooltip: 'Favourite',
                    onPressed: () => _toggleFavorite(course),
                  ),
                ],
              ),

              onTap: () => _openCourseDetail(course),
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
          onTap: () async {
            Navigator.pop(context);
            await _removeCourse(course);
          },
        ),
      ],
    ),
  ),
),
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