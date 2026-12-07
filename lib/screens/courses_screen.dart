import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/screens/clear_favourites_screen.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late List<Course> _courses;

  bool _isGrid = false;
  bool _reorderMode = false;

  String? _dayFilter;
  bool _favouritesOnly = false;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  @override
  void initState() {
    super.initState();
    _courses = List.of(sampleCourses); // our own copy, safe to change
  }

  List<Course> get _visibleCourses {
    return _courses.where((c) {
      final matchesDay = _dayFilter == null || c.day == _dayFilter;
      final matchesFavourite = !_favouritesOnly || c.isFavorite;
      return matchesDay && matchesFavourite;
    }).toList();
  }

  void _toggleFavorite(Course course) {
    final index = _courses.indexOf(course);
    if (index == -1) {
      return;
    }
    setState(() {
      _courses[index] =
          course.copyWith(isFavorite: !course.isFavorite);
    });
  }

  void _toggleEnrolled(Course course) {
    final index = _courses.indexOf(course);
    if (index == -1) {
      return;
    }
    setState(() {
      _courses[index] = course.copyWith(enrolled: !course.enrolled);
    });
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(),
      ),
    );
    if (course == null) {
      return;
    }
    setState(() => _courses.add(course));
  }

  Future<void> _openDetail(Course course) async {
    final result = await Navigator.push<CourseDetailResult>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: course),
      ),
    );
    if (!mounted || result == null) {
      return;
    }
    if (result.removed) {
      _removeCourse(course);
      return;
    }
    final edited = result.course;
    if (edited != null) {
      final index = _courses.indexOf(course);
      if (index != -1) {
        setState(() => _courses[index] = edited);
      }
    }
  }

  void _removeCourse(Course course) {
    final index = _courses.indexOf(course);
    if (index == -1) {
      return;
    }
    final removed = _courses.removeAt(index);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${removed.code} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            setState(() {
              final restoreAt =
                  index > _courses.length ? _courses.length : index;
              _courses.insert(restoreAt, removed);
            });
          },
        ),
      ),
    );
  }

  void _showCourseMenu(Course course) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                course.isFavorite ? Icons.star : Icons.star_border,
              ),
              title: Text(
                course.isFavorite
                    ? 'Remove from favourites'
                    : 'Add to favourites',
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _toggleFavorite(course);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Remove'),
              onTap: () {
                Navigator.pop(sheetContext);
                _removeCourse(course);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _clearFavourites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ClearFavouritesScreen()),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() {
      _courses = _courses
          .map((c) => c.isFavorite ? c.copyWith(isFavorite: false) : c)
          .toList();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All favourites cleared')),
    );
  }

  void _toggleReorder() {
    setState(() {
      _reorderMode = !_reorderMode;
      if (_reorderMode) {
        // Reordering only makes sense on the full, unfiltered list.
        _isGrid = false;
        _dayFilter = null;
        _favouritesOnly = false;
      }
    });
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      final moved = _courses.removeAt(oldIndex);
      _courses.insert(newIndex, moved);
    });
  }

  void _sortByDay() {
    const order = {
      'Monday': 1,
      'Tuesday': 2,
      'Wednesday': 3,
      'Thursday': 4,
      'Friday': 5,
      'Saturday': 6,
      'Sunday': 7,
    };
    setState(() {
      _courses.sort(
        (a, b) => (order[a.day] ?? 99).compareTo(order[b.day] ?? 99),
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sorted by day')),
    );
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
    final visible = _visibleCourses;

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
            icon: Icon(_reorderMode ? Icons.check : Icons.swap_vert),
            tooltip: _reorderMode ? 'Finish reordering' : 'Reorder mode',
            onPressed: _toggleReorder,
          ),
          IconButton(
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list),
            tooltip: _isGrid ? 'List view' : 'Grid view',
            onPressed: () => setState(() {
              _isGrid = !_isGrid;
              if (_isGrid) {
                _reorderMode = false;
              }
            }),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'clear-favourites') {
                _clearFavourites();
              } else if (value == 'sort-by-day') {
                _sortByDay();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'sort-by-day',
                child: ListTile(
                  leading: Icon(Icons.sort),
                  title: Text('Sort by day'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'clear-favourites',
                child: ListTile(
                  leading: Icon(Icons.star_outline),
                  title: Text('Clear all favourites'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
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
          if (_reorderMode)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Reorder mode: long-press a row and drag it up or down.',
                textAlign: TextAlign.center,
              ),
            )
          else
            _buildFilterBar(),
          Expanded(
            child: _courses.isEmpty
                ? _buildEmptyState()
                : visible.isEmpty
                    ? _buildNoMatches()
                    : _buildContent(visible),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          FilterChip(
            label: const Text('★ Favourites only'),
            selected: _favouritesOnly,
            onSelected: (selected) =>
                setState(() => _favouritesOnly = selected),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('All days'),
            selected: _dayFilter == null,
            onSelected: (_) => setState(() => _dayFilter = null),
          ),
          for (final day in _days) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text(day),
              selected: _dayFilter == day,
              onSelected: (_) => setState(() => _dayFilter = day),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContent(List<Course> visible) {
    if (_reorderMode) {
      return ReorderableListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: visible.length,
        onReorderItem: _onReorder,
        itemBuilder: (context, index) {
          final course = visible[index];
          return ListTile(
            key: ValueKey(course.code),
            leading: CircleAvatar(
              backgroundColor:
                  Theme.of(context).colorScheme.primaryContainer,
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
            trailing: const Icon(Icons.drag_handle),
          );
        },
      );
    }
    if (_isGrid) {
      return GridView.builder(
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.1,
        ),
        itemCount: visible.length,
        itemBuilder: (context, index) {
          final course = visible[index];
          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openDetail(course),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(course.icon, size: 40),
                    const SizedBox(height: 8),
                    Text(
                      course.code,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      course.name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      course.day,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: visible.length,
      itemBuilder: (context, index) =>
          _buildListRow(visible[index], index),
    );
  }

  Widget _buildListRow(Course course, int index) {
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
            ) ??
            false;
      },
      onDismissed: (_) => _removeCourse(course),
      child: ListTile(
        tileColor: index.isOdd
            ? Colors.black.withValues(alpha: 0.03)
            : null,
        leading: Tooltip(
          message: course.enrolled
              ? 'Enrolled — tap to unenroll'
              : 'Tap to mark enrolled',
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _toggleEnrolled(course),
            child: CircleAvatar(
              backgroundColor:
                  Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                course.enrolled ? Icons.check_circle : course.icon,
                color: course.enrolled
                    ? Colors.green
                    : Theme.of(context)
                        .colorScheme
                        .onPrimaryContainer,
              ),
            ),
          ),
        ),
        title: Text(course.code),
        subtitle: Text(
          '${course.name} · ${course.day}\n'
          '${course.time} · ${course.venue} · '
          '${course.instructor ?? 'TBA'}',
        ),
        isThreeLine: true,
        trailing: IconButton(
          icon: Icon(
            course.isFavorite ? Icons.star : Icons.star_border,
            color: course.isFavorite ? Colors.amber : null,
          ),
          tooltip: course.isFavorite
              ? 'Remove from favourites'
              : 'Add to favourites',
          onPressed: () => _toggleFavorite(course),
        ),
        onTap: () => _openDetail(course),
        onLongPress: () => _showCourseMenu(course),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.menu_book_outlined, size: 64),
            const SizedBox(height: 12),
            const Text(
              'No courses — add one below.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _addCourse,
              icon: const Icon(Icons.add),
              label: const Text('Add a course'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoMatches() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.filter_alt_off, size: 64),
            const SizedBox(height: 12),
            const Text('No courses match this filter.'),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => setState(() {
                _dayFilter = null;
                _favouritesOnly = false;
              }),
              child: const Text('Clear filters'),
            ),
          ],
        ),
      ),
    );
  }
}
