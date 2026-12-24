import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:flutter/material.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  static const _days = ['All', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

  late List<Course> _courses; // our own editable copy
  bool _isGrid = false;
  bool _favOnly = false;
  String _selectedDay = 'All';

  @override
  void initState() {
    super.initState();
    _courses = List.of(courses);
  }

  List<Course> get _visibleCourses => _courses
      .where((c) => _selectedDay == 'All' || c.days.contains(_selectedDay))
      .where((c) => !_favOnly || c.isFavorite)
      .toList();

  void _toggleFavorite(Course course) {
    final i = _courses.indexOf(course);
    setState(() => _courses[i] = course.copyWith(isFavorite: !course.isFavorite));
  }

  void _toggleEnrolled(Course course) {
    final i = _courses.indexOf(course);
    setState(() => _courses[i] = course.copyWith(enrolled: !course.enrolled));
  }

  Future<void> _addCourse() async {
    final course = await showDialog<Course>(
      context: context,
      builder: (_) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(),
      ),
    );
    if (course == null) return;
    setState(() => _courses.add(course));
  }

  Future<void> _confirmRemove(Course course) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Are you sure?'),
        content: Text('Remove ${course.code}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (ok == true) setState(() => _courses.remove(course));
  }

  Future<void> _openDetail(Course course) async {
    // Capture the course (not the position) before awaiting.
    final removed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );
    if (removed == true) {
      setState(() => _courses.remove(course));
    }
  }

  Future<void> _clearFavourites() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ConfirmScreen(
            message: 'This will clear all your favourite courses.'),
      ),
    );
    if (ok != true) return; // false or null (system back) = cancelled
    setState(() {
      _courses = [for (final c in _courses) c.copyWith(isFavorite: false)];
    });
  }

  // ---- week 10: class reminders ----

  static const _weekdays = {
    'Monday': DateTime.monday,
    'Tuesday': DateTime.tuesday,
    'Wednesday': DateTime.wednesday,
    'Thursday': DateTime.thursday,
    'Friday': DateTime.friday,
    'Saturday': DateTime.saturday,
    'Sunday': DateTime.sunday,
  };

  /// Start of '3:30 PM - 4:50 PM' as (hour, minute) in 24h, or null.
  static (int, int)? _startTime(String time) {
    final m = RegExp(r'(\d{1,2}):(\d{2})\s*(AM|PM)?', caseSensitive: false)
        .firstMatch(time);
    if (m == null) return null;
    var hour = int.parse(m.group(1)!);
    final minute = int.parse(m.group(2)!);
    final ampm = m.group(3)?.toUpperCase();
    if (ampm == 'PM' && hour != 12) hour += 12;
    if (ampm == 'AM' && hour == 12) hour = 0;
    return (hour, minute);
  }

  static const _lead = Duration(minutes: 15); // remind this long before class

  // Class exercise (weekday correctness): the next real class, across all of
  // the course's days -- today if it is still ahead, else later in the week.
  // "Still ahead" means its REMINDER (start - 15 min) is still ahead, otherwise
  // the reminder would already be in the past and never fire.
  //  - Tuesday 3:30 PM, asked Tuesday 10:00 AM -> today 3:30 PM
  //  - Tuesday 3:30 PM, asked Tuesday 3:20 PM  -> next Tuesday 3:30 PM
  //    (today's 3:15 PM reminder has already passed)
  //  - Tue + Thu 3:30 PM, asked Wednesday 9:00 PM -> this Thursday 3:30 PM
  DateTime? _nextOccurrence(List<String> days, String time) {
    final start = _startTime(time);
    if (start == null) return null;
    final now = DateTime.now();
    DateTime? best;
    for (final day in days) {
      final target = _weekdays[day];
      if (target == null) continue;
      final ahead = (target - now.weekday + 7) % 7; // 0 = today
      var when = DateTime(
          now.year, now.month, now.day + ahead, start.$1, start.$2);
      if (!when.subtract(_lead).isAfter(now)) {
        when = DateTime(when.year, when.month, when.day + 7, start.$1, start.$2);
      }
      if (best == null || when.isBefore(best)) best = when;
    }
    return best;
  }

  Future<void> _toggleReminder(Course course) async {
    final messenger = ScaffoldMessenger.of(context);
    final id = course.code.hashCode; // stable id per course
    if (course.reminderOn) {
      await ReminderService.cancel(id);
      messenger.showSnackBar(
          SnackBar(content: Text('Reminder for ${course.code} cancelled')));
    } else {
      final next = _nextOccurrence(course.days, course.time);
      if (next == null) {
        messenger.showSnackBar(SnackBar(
            content: Text('${course.code} has no class time to remind about')));
        return;
      }
      final when = next.subtract(_lead);
      final ok = await ReminderService.schedule(
        id,
        course.code,
        '${course.name} starts in 15 minutes',
        when,
      );
      if (!ok) {
        // never pretend: bell stays off if nothing was scheduled
        messenger.showSnackBar(const SnackBar(
            content: Text('That reminder time has already passed')));
        return;
      }
      messenger.showSnackBar(SnackBar(
          content: Text('Reminder set: ${_weekdayName(when)} '
              '${_hhmm(when)} (15 min before ${course.code})')));
    }
    if (!mounted) return;
    final i = _courses.indexOf(course);
    if (i == -1) return;
    setState(() =>
        _courses[i] = course.copyWith(reminderOn: !course.reminderOn));
  }

  static String _weekdayName(DateTime d) =>
      _weekdays.entries.firstWhere((e) => e.value == d.weekday).key;

  static String _hhmm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Widget _bellButton(Course course) => IconButton(
        tooltip: course.reminderOn ? 'Cancel reminder' : 'Remind me 15 min before',
        icon: Icon(
          course.reminderOn
              ? Icons.notifications_active
              : Icons.notifications_none,
          color: course.reminderOn ? Colors.deepOrange : null,
        ),
        onPressed: () => _toggleReminder(course),
      );

  Widget _starButton(Course course) => IconButton(
        icon: Icon(
          course.isFavorite ? Icons.star : Icons.star_border,
          color: course.isFavorite ? Colors.amber : null,
        ),
        onPressed: () => _toggleFavorite(course),
      );

  // week 9: an enrolled course asks before a swipe removes it.
  Future<bool> _confirmSwipe(Course course) async {
    if (!course.enrolled) return true;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Remove enrolled course?'),
            content: Text('${course.code} is enrolled -- remove anyway?'),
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
        false; // closed by tapping outside = Keep
  }

  void _removeWithUndo(Course course) {
    // Position in the full list, not in the filtered one.
    final index = _courses.indexOf(course);
    setState(() => _courses.removeAt(index));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${course.code} removed'),
        persist: false, // still disappears on its own despite the action
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () => setState(
            () => _courses.insert(index.clamp(0, _courses.length), course),
          ),
        ),
      ),
    );
  }

  void _showCourseMenu(Course course) {
    showModalBottomSheet(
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
    );
  }

  // Exercise: drag-to-reorder uses long-press by default, which conflicts with
  // the long-press bottom sheet because both listen for the same gesture, so
  // reordering starts from the drag handle instead.
  void _reorder(List<Course> items, int oldIndex, int newIndex) {
    // onReorderItem already adjusts newIndex, so no "newIndex--" is needed.
    final moved = items[oldIndex];
    final target = items[newIndex];
    setState(() {
      final to = _courses.indexOf(target);
      _courses.remove(moved);
      _courses.insert(to, moved);
    });
  }

  // Swipe-remove is list view only: Dismissible does not work well in a grid.
  Widget _buildList(List<Course> items) {
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: items.length,
      onReorderItem: (oldIndex, newIndex) =>
          _reorder(items, oldIndex, newIndex),
      itemBuilder: (context, index) {
        final course = items[index];
        return Dismissible(
          key: ValueKey(course.code),
          direction: DismissDirection.endToStart,
          background: Container(
            color: Colors.red.shade400,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          confirmDismiss: (_) => _confirmSwipe(course),
          onDismissed: (_) => _removeWithUndo(course),
          child: ListTile(
            isThreeLine: true,
            shape: Border(
              bottom: BorderSide(color: Theme.of(context).dividerColor),
            ),
            // Tap the icon to enrol; tap the row to open the detail page.
            leading: IconButton(
              tooltip: course.enrolled ? 'Unenrol' : 'Enrol',
              icon: Icon(
                course.enrolled ? Icons.check_circle : course.icon,
                color: course.enrolled ? Colors.green : null,
              ),
              onPressed: () => _toggleEnrolled(course),
            ),
            title: Text('${course.code} · ${course.name}'),
            subtitle: Text(
              '${course.daysLabel} · ${course.time}\n${course.venue}\n${course.lecturer}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _bellButton(course),
                _starButton(course),
                ReorderableDragStartListener(
                  index: index,
                  child: const Icon(Icons.drag_handle),
                ),
              ],
            ),
            onTap: () => _openDetail(course),
            onLongPress: () => _showCourseMenu(course),
          ),
        );
      },
    );
  }

  Widget _buildGrid(List<Course> items) {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.85,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final course = items[index];
        return Card(
          child: InkWell(
            onTap: () => _openDetail(course),
            onLongPress: () => _confirmRemove(course),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: course.enrolled ? 'Unenrol' : 'Enrol',
                        iconSize: 32,
                        icon: Icon(
                          course.enrolled ? Icons.check_circle : course.icon,
                          color: course.enrolled ? Colors.green : null,
                        ),
                        onPressed: () => _toggleEnrolled(course),
                      ),
                      const SizedBox(height: 6),
                      Text(course.code,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(course.name,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text('${course.daysLabel} · ${course.time}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12)),
                      Text(course.venue,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      Text(course.lecturer,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: Colors.black54)),
                    ],
                  ),
                ),
                Positioned(top: 0, right: 0, child: _starButton(course)),
                Positioned(top: 0, left: 0, child: _bellButton(course)),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleCourses;

    var totalCh = 0;
    for (final c in _courses) {
      totalCh += c.creditHours;
    }
    final enrolledCh = _courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            tooltip: 'Clear all favourites',
            icon: const Icon(Icons.star_border),
            onPressed: _clearFavourites,
          ),
          IconButton(
            tooltip: 'Add course',
            icon: const Icon(Icons.add),
            onPressed: _addCourse,
          ),
          IconButton(
            tooltip: _isGrid ? 'Show as list' : 'Show as grid',
            icon: Icon(_isGrid ? Icons.view_list : Icons.grid_view),
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  '${_courses.length} courses · $totalCh credit hours\n'
                  'Enrolled: $enrolledCh CH',
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('★ favourites only'),
                selected: _favOnly,
                onSelected: (v) => setState(() => _favOnly = v),
              ),
            ),
          ),
          SizedBox(
            height: 56,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: _days.length,
              itemBuilder: (context, index) {
                final day = _days[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  child: ChoiceChip(
                    label: Text(day),
                    selected: _selectedDay == day,
                    onSelected: (_) => setState(() => _selectedDay = day),
                  ),
                );
              },
            ),
          ),
          Expanded(
            // Homework: a real empty state once every course is removed.
            child: _courses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No courses -- add one below'),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _addCourse,
                          icon: const Icon(Icons.add),
                          label: const Text('Add course'),
                        ),
                      ],
                    ),
                  )
                : items.isEmpty
                ? const Center(child: Text('No classes to show'))
                : (_isGrid ? _buildGrid(items) : _buildList(items)),
          ),
        ],
      ),
    );
  }
}
