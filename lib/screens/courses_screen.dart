import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favourites_screen.dart';
class CoursesScreen extends StatefulWidget {
const CoursesScreen({super.key});

@override
State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
    bool _isGrid = false; // ← NEW
    String _selectedDay = 'All'; 
  final List<String> _days = ['All', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  bool _showFavoritesOnly = false; // <-- NEW

  late List<Course> _courses;
  @override
  void initState() {
  super.initState();
  _courses = List.of(sampleCourses); // our own copy, safe to change
  }

  void toggleFavorite(int index) {
    setState(() {
      // This replaces the old course with a new copy where isFavorite is flipped
      _courses[index] = _courses[index].copyWith(
        isFavorite: !_courses[index].isFavorite,
      );
    });
  }

  void _toggleEnrolled(int index) {
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,
      );
    });
  }

@override
Widget build(BuildContext context) {
    // 1. First, filter by day (Notice we use 'var' instead of 'final' now!)
    var shown = _selectedDay == 'All' 
        ? _courses
        : _courses.where((c) => c.days.contains(_selectedDay)).toList();

    // 2. Then, filter by favorites if the toggle is turned on
    if (_showFavoritesOnly) {
      shown = shown.where((c) => c.isFavorite).toList();
    }

    // 3. Calculate total credit hours for the items currently on screen
    int totalCh = 0;
    for (final c in shown) {
      totalCh = totalCh + c.creditHours;
    }

    // 4. Calculate total enrolled hours from the master list
    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);
    
return Scaffold(
  floatingActionButton: FloatingActionButton(
  onPressed: () async {
    // 'await' pauses this code until the dialog closes
    final newCourse = await showDialog<Course>(
      context: context,
      builder: (context) => AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
    );

    // If they pressed 'Add' (and didn't just hit Cancel), add it to the list!
    if (newCourse != null) {
      setState(() {
        _courses.add(newCourse);
      });
    }
  },
  child: const Icon(Icons.add),
),
appBar: AppBar(
title: const Text('My Courses'),
actions: [
IconButton(
icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list), // ← CHANGED
tooltip: 'Grid view',
onPressed: () => setState(() => _isGrid = !_isGrid), // ← CHANGED
),
IconButton(
  icon: const Icon(Icons.star_border),
  tooltip: 'Clear Favourites',
  onPressed: () async {
    // 1. Open the full confirmation screen
    final shouldClear = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const ClearFavoritesScreen()),
    );

    // 2. If they pressed Yes, loop through and remove all stars
    if (shouldClear == true) {
      setState(() {
        for (int i = 0; i < _courses.length; i++) {
          if (_courses[i].isFavorite) {
            _courses[i] = _courses[i].copyWith(isFavorite: false);
          }
        }
      });
    }
  },
),
],
),
body: Column( // ← CHANGED
children: [
Card( // ← NEW
margin: const EdgeInsets.all(12),
child: Padding(
padding: const EdgeInsets.all(12),
child: Text(
  '${shown.length} courses · $totalCh credit hours\n' // \n starts a new line
  'Enrolled: $enrolledCh CH', 
),
),
),
SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
      children: [
        // --- NEW: FAVORITES CHIP ---
        Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: FilterChip(
            label: const Text('⭐ Favourites only'),
            selected: _showFavoritesOnly,
            onSelected: (bool selected) {
              setState(() {
                _showFavoritesOnly = selected;
              });
            },
          ),
        ),
        
        // --- EXISTING DAYS CHIPS ---
        ..._days.map((day) {
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: FilterChip(
              label: Text(day),
              selected: _selectedDay == day,
              onSelected: (bool selected) {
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
Expanded(
child: _courses.isEmpty // Week 9 Homework 2: empty state when every course is removed
? Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('No courses — add one below'),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () async {
            // opens the same Week 5 add popup as the + button
            final newCourse = await showDialog<Course>(
              context: context,
              builder: (context) => AddCourseDialog(existingCodes: _courses.map((c) => c.code).toList()),
            );
            if (newCourse != null) {
              setState(() {
                _courses.add(newCourse);
              });
            }
          },
          icon: const Icon(Icons.add),
          label: const Text('Add course'),
        ),
      ],
    ),
  )
: shown.isEmpty // ← CHANGED
? const Center(child: Text('No classes! Alhamdulillah :)'))
: _isGrid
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
: ReorderableListView.builder( // <- CHANGED (Exercise)
padding: const EdgeInsets.symmetric(vertical: 8),
itemCount: shown.length,
onReorder: (oldIndex, newIndex) { // <- ADD
  setState(() {
    final moved = _courses.removeAt(oldIndex);
    if (newIndex > oldIndex) newIndex--; // the famous fix — see below
    _courses.insert(newIndex, moved);
  });
},
itemBuilder: (context, index) {
final course = shown[index];
// Swipe-to-remove is in the list view only — Dismissible does not really work in the grid view.
return Dismissible( // <- ADD
  key: ValueKey(course.code),
  direction: DismissDirection.endToStart, // swipe right -> left only
  background: Container(
    color: Colors.red.shade400, // revealed behind the row
    alignment: Alignment.centerRight,
    padding: const EdgeInsets.only(right: 24),
    child: const Icon(Icons.delete, color: Colors.white),
  ),
  confirmDismiss: (_) async { // <- ADD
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
        false; // dialog closed by tapping outside -> treat as "Keep"
  }, // <- ADD
  onDismissed: (_) { // <- UPDATE
    final removed = _courses.removeAt(index); // remember WHAT you removed
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${removed.code} removed'),
      action: SnackBarAction(
        label: 'UNDO',
        onPressed: () =>
            setState(() => _courses.insert(index, removed)),
      ),
    ));
  }, // <- UPDATE
  child: ListTile(
tileColor: index.isOdd
? Colors.black.withValues(alpha: 0.03)
: null,
leading: CircleAvatar(
  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
  child: Icon(
    course.enrolled ? Icons.check_circle : course.icon, // Green tick if enrolled
    color: course.enrolled 
        ? Colors.green 
        : Theme.of(context).colorScheme.onPrimaryContainer,
  ),
),
title: Text(course.code),
subtitle: Text('${course.days.join(', ')} · ${course.time} · ${course.venue}'),
trailing: Row(
  mainAxisSize: MainAxisSize.min, // Keeps the row from taking up the whole tile
  children: [
    Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text('${course.creditHours} CH'),
        Text(course.instructor ?? 'TBA', style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    ),
    // --- NEW STAR BUTTON ---
    IconButton(
      icon: Icon(
        course.isFavorite ? Icons.star : Icons.star_border,
        color: course.isFavorite ? Colors.amber : null,
      ),
      onPressed: () {
        // Find the actual index of this course in the main _courses list
        final realIndex = _courses.indexWhere((c) => c.code == course.code);
        toggleFavorite(realIndex);
      },
    ),
  ],
),

onTap: () async {
  // We use dynamic (or Object?) because the result could be a bool OR a Course
  final result = await Navigator.push<dynamic>(
    context,
    MaterialPageRoute(builder: (context) => CourseDetailScreen(course: course)),
  );

  if (result == true) {
    // They pressed the Delete button
    setState(() {
      _courses.remove(course);
    });
  } else if (result is Course) {
    // They pressed the Edit button and saved
    setState(() {
      final index = _courses.indexWhere((c) => c.code == course.code);
      if (index != -1) {
        _courses[index] = result;
      }
    });
  }
},

onLongPress: () => showModalBottomSheet( // <- ADD
  context: context,
  builder: (context) => SafeArea(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(
        leading: const Icon(Icons.star),
        title: const Text('Toggle favourite'),
        onTap: () {
          toggleFavorite(index);
          Navigator.pop(context); // close the menu
        },
      ),
      ListTile(
        leading: const Icon(Icons.delete),
        title: const Text('Remove'),
        onTap: () {
          _courses.removeAt(index);
          setState(() {});
          Navigator.pop(context); // close the menu
        },
      ),
    ]),
  ),
), // <- ADD
),
); // <- ADD
},
),
),
],
),
); 
}
}