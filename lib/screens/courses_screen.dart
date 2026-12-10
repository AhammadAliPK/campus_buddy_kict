import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; // <- ADD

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
    // Create a modifiable copy of the sample data
    _courses = List.of(sampleCourses);     
  }

  void _toggleFavorite(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  void _toggleEnrolled(int index) { // NEW: same shape as the star
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
  }

  Future<void> _addCourse() async { // CHANGED: was _openAddDialog
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(),
      ),
    );
    if (course == null) return; // the user cancelled, so do nothing
    setState(() => _courses.add(course));
  }


  bool _isGrid = false; // ← NEW
  String _selectedDay = 'Monday'; // ← NEW

  final List<String> _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday']; // ← NEW

  DateTime _nextOccurrence(String day, String time) {         // <- ADD
    final parts = time.split(':');
    final now = DateTime.now();
    var when = DateTime(now.year, now.month, now.day,
      int.parse(parts[0]), int.parse(parts[1]));
    // crude: if that time already passed today -> tomorrow
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    return when;
  }

  @override
  Widget build(BuildContext context) {
    int totalCh = 0; // ← NEW
    for (final c in _courses) { // ← NEW
      totalCh = totalCh + c.creditHours; // ← NEW
    } // ← NEW

    final enrolledCh = _courses // NEW
      .where((c) => c.enrolled)
      .fold<int>(0, (sum, c) => sum + c.creditHours);

    final shown = sampleCourses.where((c) => c.day == _selectedDay).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _addCourse, // ← NEW
          ),
          IconButton(
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list), // ← CHANGED
            tooltip: 'Grid view',
            onPressed: () => setState(() => _isGrid = !_isGrid), // ← CHANGED
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Clear all favourites',
            onPressed: () async {
              // 1. Open the confirmation screen and wait for the result (true/false)
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Clear all favourites?'),
                    content: const Text(
                      'This will remove the favourite star from every course.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
              );

              // 2. If user pressed "Yes" (true), clear the favorites using setState
              if (confirm == true) {
                setState(() {
                    for (var i = 0; i < _courses.length; i++) {
                      _courses[i] = _courses[i].copyWith(isFavorite: false);
                  }
                });
              }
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
                '${_courses.length} courses · $totalCh credit hours\n' // ← UPDATED
                'Enrolled: $enrolledCh CH'),   // ← NEW: the second line
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: _days.map((day) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(day),
                    selected: _selectedDay == day,
                    onSelected: (bool selected) {
                      if (selected) {
                        setState(() {
                          _selectedDay = day;
                        });
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          
          Expanded(
            child: _isGrid // ← CHANGED
            ? GridView.builder(
                padding: const EdgeInsets.all(8),
                gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, // two cards per row
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: _courses.length,
                itemBuilder: (context, index) {
                  final course = _courses[index];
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
            : shown.isEmpty
            ? const Center(
                child: Text(
                  'No classes! Alhamdulillah :)',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                ),
              )  
            : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _courses.length,
              itemBuilder: (context, index) {
                final course = _courses[index];
                return Dismissible(
                  key: ValueKey(course.code),
                  direction: DismissDirection.endToStart,   // swipe right -> left only
                  background: Container(
                    color: Colors.red.shade400,             // revealed behind the row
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
                        content: Text('${course.code} is enrolled — remove anyway?'),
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
                    false;  // dialog closed by tapping outside -> treat as "Keep"
                  },
                  onDismissed: (_) {
                    final removed = _courses.removeAt(index); // remember WHAT you removed
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('${removed.code} removed'),
                      action: SnackBarAction(
                        label: 'UNDO',
                        onPressed: () => setState(() => _courses.insert(index, removed)),
                      ),
                    ));
                  },
                  child: ListTile(
                    // ‹ your WHOLE existing ListTile, unchanged:
                    // leading CircleAvatar, title, subtitle, trailing star, onTap —
                    // everything you already have, just pasted in here
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(
                        course.enrolled // CHANGED: was course.icon
                        ? Icons.check_circle
                        : course.icon,
                        color: course.enrolled // CHANGED
                        ? Colors.green
                        : Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                    title: Text(course.code),
                    subtitle: Text(
                      '${course.name} · ${course.day}', // CHANGED: day moved in here
                    ),
                    trailing: Row( 
                      mainAxisSize: MainAxisSize.min,  // ← NEW: so the row doesn't take up the whole width
                      children: [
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
                          },                                                // <- UPDATE
                        ),  
                        IconButton( // CHANGED: was Text(course.day)
                          icon: Icon(
                            course.isFavorite ? Icons.star : Icons.star_border,
                            color: course.isFavorite ? Colors.amber : null,
                          ),
                          onPressed: () => _toggleFavorite(index),
                        ),
                      ],
                    ),
                    onTap: () async {
                      final removed = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CourseDetailScreen(course: _courses[index]),
                        ),
                      );
                      if (removed == true) {
                        setState(() => _courses.removeAt(index));
                      }
                    }, // ← CHANGED
                    onLongPress: () => showModalBottomSheet(
                      context: context,
                      builder: (context) => SafeArea(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          ListTile(
                            leading: const Icon(Icons.star),
                            title: const Text('Toggle favourite'),
                            onTap: () {
                              _toggleFavorite(index);
                              Navigator.pop(context);
                            },
                          ),
                          ListTile(
                            leading: const Icon(Icons.delete),
                            title: const Text('Remove'),
                            onTap: () {
                              _courses.removeAt(index);
                              setState(() {});
                              Navigator.pop(context);
                            },
                          ),
                        ]),
                      ),
                    ),
                    tileColor: index.isOdd // ← NEW
                    ? Colors.black.withValues(alpha: 0.03)
                    : null,
                  ),
                );
              },
            ),
          )
        ]    
      )  
    );
  }
}