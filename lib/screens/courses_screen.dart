import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; // Week 10

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool isGrid = false;
  late List<Course> courses;

  @override
  void initState() {
    super.initState();
    courses = List.of(sampleCourses);
  }

  void toggleFavorite(int index) {
    setState(() {
      courses[index] = courses[index].copyWith(
        isFavorite: !courses[index].isFavorite,
      );
    });
  }

  void toggleEnrolled(int index) {
    setState(() {
      courses[index] = courses[index].copyWith(
        enrolled: !courses[index].enrolled,
      );
    });
  }

  Future<void> addCourse() async {
    final course = await showCupertinoDialog<Course>(
      context: context,
      builder: (context) => const AddCourseDialog(),
    );
    if (course == null) return;
    setState(() => courses.add(course));
  }

  Future<void> openDetail(int index) async {
    final removed = await Navigator.push<bool>(
      context,
      CupertinoPageRoute(
        builder: (context) => CourseDetailScreen(course: courses[index]),
      ),
    );

    if (removed == true) {
      setState(() => courses.removeAt(index));
    }
  }

  // ---------- Week 9 ----------

  /// Step 3 — ask first, but ONLY for enrolled courses.
  /// true = go ahead and remove, false = the row snaps back.
  Future<bool> confirmRemove(Course course) async {
    if (!course.enrolled) return true; // not enrolled -> just remove it
    final answer = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Remove enrolled course?'),
        content: Text('${course.code} is enrolled — remove anyway?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    return answer ?? false; // closed some other way -> treat as "Keep"
  }

  /// Step 4 — remove + UNDO snack bar
  void removeWithUndo(int index) {
    final removed = courses.removeAt(index); // remember WHAT you removed
    setState(() {});
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('${removed.code} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () => setState(() {
            // put it back at the same place (or at the end if the list shrank)
            final at = index > courses.length ? courses.length : index;
            courses.insert(at, removed);
          }),
        ),
      ));
  }

  /// Step 6 — long-press menu that slides up from the bottom
  void showCourseMenu(int index) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(courses[index].code),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              toggleFavorite(index);
              Navigator.pop(context); // close the menu
            },
            child: const Text('Toggle favourite'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(context); // close the menu
              removeWithUndo(index);
            },
            child: const Text('Remove'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  // ---------- Week 10 ----------

  /// Small helper: show a short message at the bottom of this tab.
  void showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(text),
      ));
  }

  /// Step 13 — the next time this class happens (crude: ignores the day).
  DateTime _nextOccurrence(String day, String time) {
    final parts = time.split(':');
    final now = DateTime.now();
    var when = DateTime(now.year, now.month, now.day,
        int.parse(parts[0]), int.parse(parts[1]));
    // crude: if that time already passed today -> tomorrow
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    return when;
  }

  /// Step 15 — bell tapped: cancel if on, otherwise schedule 15 min before.
  Future<void> toggleReminder(int index) async {
    final course = courses[index];

    if (course.time.isEmpty) {
      showMessage('${course.code} has no class time yet (set it in data/courses.dart)');
      return;
    }

    if (course.reminderOn) {
      await ReminderService.cancel(course.code.hashCode);
      showMessage('${course.code}: reminder cancelled');
    } else {
      final when = _nextOccurrence(course.day, course.time)
          .subtract(const Duration(minutes: 15));
      if (!when.isAfter(DateTime.now())) {
        showMessage('${course.code} starts in under 15 minutes — no reminder');
        return;
      }
      await ReminderService.schedule(
        course.code.hashCode, // stable id per course
        course.code,
        '${course.name} starts in 15 minutes',
        when,
      );
      final hh = when.hour.toString().padLeft(2, '0');
      final mm = when.minute.toString().padLeft(2, '0');
      showMessage('${course.code}: reminder set for $hh:$mm');
    }

    if (!mounted) return;
    setState(() => courses[index] =
        courses[index].copyWith(reminderOn: !course.reminderOn));
  }

  // ---------- the screen ----------

  @override
  Widget build(BuildContext context) {
    int totalCh = 0;
    for (final c in courses) {
      totalCh += c.creditHours;
    }

    final enrolledCh = courses
        .where((c) => c.enrolled)
        .fold<int>(0, (sum, c) => sum + c.creditHours);

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('My Courses'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: addCourse,
          child: const Icon(CupertinoIcons.add),
        ),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => setState(() => isGrid = !isGrid),
          child: Icon(
            isGrid ? CupertinoIcons.square_grid_2x2 : CupertinoIcons.list_bullet,
          ),
        ),
      ),
      // Week 9: a transparent Scaffold instead of Material(transparency).
      // Same look, but now SnackBars (UNDO) can appear on this tab.
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: CupertinoColors.secondarySystemBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Summary',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: CupertinoColors.label,
                      ),
                    ),
                    Text(
                      '${courses.length} courses • $totalCh CH\nEnrolled: $enrolledCh CH',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: CupertinoColors.systemGrey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: isGrid
                    // Swipe-to-remove is NOT used in the grid — Dismissible
                    // only works properly in the list view.
                    ? GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.1,
                        ),
                        itemCount: courses.length,
                        itemBuilder: (context, index) {
                          final course = courses[index];
                          return Container(
                            decoration: BoxDecoration(
                              color: CupertinoColors.secondarySystemBackground,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: CupertinoButton(
                              padding: const EdgeInsets.all(8),
                              onPressed: () => openDetail(index),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    course.enrolled
                                        ? CupertinoIcons.check_mark_circled_solid
                                        : course.icon,
                                    size: 32,
                                    color: course.enrolled
                                        ? CupertinoColors.activeGreen
                                        : CupertinoColors.activeBlue,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    course.code,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: CupertinoColors.label,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    course.name,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: CupertinoColors.systemGrey,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: courses.length,
                        itemBuilder: (context, index) {
                          final course = courses[index];

                          // Step 2 — swipe right-to-left to remove
                          return Dismissible(
                            key: ValueKey(course.code), // by code, NEVER index
                            direction: DismissDirection.endToStart,
                            background: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.only(right: 24),
                              alignment: Alignment.centerRight,
                              decoration: BoxDecoration(
                                color: CupertinoColors.destructiveRed,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(CupertinoIcons.delete,
                                  color: CupertinoColors.white),
                            ),
                            confirmDismiss: (_) => confirmRemove(course), // Step 3
                            onDismissed: (_) => removeWithUndo(index),     // Step 4

                            // Step 6 — long-press anywhere on the row
                            child: GestureDetector(
                              onLongPress: () => showCourseMenu(index),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color:
                                      CupertinoColors.secondarySystemBackground,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: CupertinoButton(
                                  padding: const EdgeInsets.all(10),
                                  onPressed: () => openDetail(index),
                                  child: Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () => toggleEnrolled(index),
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: course.enrolled
                                                ? CupertinoColors.activeGreen
                                                    .withValues(alpha: 0.12)
                                                : CupertinoColors.activeBlue
                                                    .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Icon(
                                            course.enrolled
                                                ? CupertinoIcons
                                                    .check_mark_circled_solid
                                                : course.icon,
                                            color: course.enrolled
                                                ? CupertinoColors.activeGreen
                                                : CupertinoColors.activeBlue,
                                            size: 22,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              course.code,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 15,
                                                color: CupertinoColors.label,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              course.time.isEmpty
                                                  ? '${course.name} • ${course.day}'
                                                  : '${course.name} • ${course.day} ${course.time}',
                                              style: const TextStyle(
                                                color:
                                                    CupertinoColors.systemGrey,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Week 10 — the bell (Step 14 + 15)
                                      CupertinoButton(
                                        padding: EdgeInsets.zero,
                                        onPressed: () => toggleReminder(index),
                                        child: Icon(
                                          course.reminderOn
                                              ? Icons.notifications_active
                                              : Icons.notifications_none,
                                          color: course.reminderOn
                                              ? CupertinoColors.activeOrange
                                              : CupertinoColors.systemGrey,
                                        ),
                                      ),
                                      CupertinoButton(
                                        padding: EdgeInsets.zero,
                                        onPressed: () => toggleFavorite(index),
                                        child: Icon(
                                          course.isFavorite
                                              ? CupertinoIcons.star_fill
                                              : CupertinoIcons.star,
                                          color: course.isFavorite
                                              ? CupertinoColors.systemYellow
                                              : CupertinoColors.systemGrey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}