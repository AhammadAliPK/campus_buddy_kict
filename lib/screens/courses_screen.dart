import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/course_store.dart';

import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:campus_buddy_kict/utils/reminder_helper.dart';
import 'package:campus_buddy_kict/data/courses.dart';
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favourites_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false;
  final Set<String> _busyReminders = {};
  bool _loadingCourses = true;
  String? _courseLoadError;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    setState(() {
      _loadingCourses = true;
      _courseLoadError = null;
    });
    try {
      final loaded = await CourseStore.instance.load(List.of(sampleCourses));
      if (!mounted) return;
      sampleCourses
        ..clear()
        ..addAll(loaded);
      await _restoreReminders();
      if (!mounted) return;
      setState(() => _loadingCourses = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingCourses = false;
        _courseLoadError = e.toString();
      });
    }
  }

  Future<void> _saveCourses() async {
    try {
      await CourseStore.instance.save(sampleCourses);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save courses: $e')));
    }
  }

  void _changeCourses(VoidCallback change) {
    setState(change);
    unawaited(_saveCourses());
  }

  Future<void> _restoreReminders() async {
    if (kIsWeb) return;
    try {
      if (!sampleCourses.any((c) => c.reminderEnabled)) return;
      if (!await ReminderService.hasPermission()) return;
      for (final course in sampleCourses.where((c) => c.reminderEnabled)) {
        final when = ReminderHelper.nextReminder(course.day, course.classTime);
        await ReminderService.schedule(
          _reminderId(course),
          course.code,
          '${course.name} starts in 15 minutes',
          when,
        );
      }
    } catch (e) {
      debugPrint('Restore course reminders failed: $e');
    }
  }

  Future<void> _cancelCourseReminder(Course course) async {
    if (kIsWeb || !course.reminderEnabled) return;
    try {
      await ReminderService.init();
      await ReminderService.cancel(_reminderId(course));
    } catch (e) {
      debugPrint('Cancel reminder failed: $e');
    }
  }

  int _reminderId(Course course) {
    int id = 0;
    for (final unit in course.code.trim().toUpperCase().codeUnits) {
      id = (id * 31 + unit) & 0x7fffffff;
    }
    return id == 0 ? 1 : id;
  }

  Future<void> _toggleReminder(Course course) async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Test class reminders on Android.')),
      );
      return;
    }
    if (_busyReminders.contains(course.code)) return;

    setState(() {
      _busyReminders.add(course.code);
    });

    try {
      await ReminderService.init();

      final enabled = !course.reminderEnabled;
      DateTime? when;

      if (enabled) {
        if (!await ReminderService.hasPermission()) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Allow notifications in Android settings.'),
            ),
          );
          return;
        }
        when = ReminderHelper.nextReminder(course.day, course.classTime);

        await ReminderService.schedule(
          _reminderId(course),
          course.code,
          '${course.name} starts in 15 minutes',
          when,
        );
      } else {
        await ReminderService.cancel(_reminderId(course));
      }

      if (!mounted) return;

      final index = sampleCourses.indexWhere((c) => c.code == course.code);

      if (index == -1) {
        await ReminderService.cancel(_reminderId(course));
        return;
      }

      _changeCourses(() {
        sampleCourses[index] = sampleCourses[index].copyWith(
          reminderEnabled: enabled,
        );
      });

      final message = when == null
          ? 'Reminder cancelled'
          : 'Reminder set: ${when.day}/${when.month} at '
                '${TimeOfDay.fromDateTime(when).format(context)}';

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Reminder error: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _busyReminders.remove(course.code);
        });
      }
    }
  }

  Widget _reminderButton(Course course) {
    return IconButton(
      tooltip: course.reminderEnabled
          ? 'Cancel class reminder'
          : 'Enable class reminder',
      icon: Icon(
        course.reminderEnabled
            ? Icons.notifications_active
            : Icons.notifications_none,
        color: course.reminderEnabled ? Colors.indigo : Colors.grey,
      ),
      onPressed: _busyReminders.contains(course.code)
          ? null
          : () => _toggleReminder(course),
    );
  }

  // Clear all favourites
  Future<void> _clearFavourites() async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const ClearFavouritesScreen()),
    );

    if (!mounted) return;

    if (confirmed == true) {
      _changeCourses(() {
        for (int i = 0; i < sampleCourses.length; i++) {
          sampleCourses[i] = sampleCourses[i].copyWith(isFavorite: false);
        }
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('All favourites cleared!')));
    }
  }

  // Toggle course favourite
  void _toggleFavorite(Course course) {
    final index = sampleCourses.indexOf(course);

    if (index == -1) return;

    _changeCourses(() {
      sampleCourses[index] = course.copyWith(isFavorite: !course.isFavorite);
    });
  }

  // Week 9: Confirm enrolled course removal
  Future<bool> _confirmRemoval(Course course) async {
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
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Keep'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Remove'),
              ),
            ],
          ),
        ) ??
        false;
  }

  // Week 9: Remove course with Undo
  void _removeCourse(Course course) {
    final removedIndex = sampleCourses.indexOf(course);

    if (removedIndex == -1) return;

    _changeCourses(() {
      sampleCourses.removeAt(removedIndex);
    });
    unawaited(_cancelCourseReminder(course));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${course.code} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            if (!mounted) return;

            // Prevent duplicate course codes
            if (sampleCourses.any(
              (c) => c.code.toUpperCase() == course.code.toUpperCase(),
            )) {
              return;
            }

            _changeCourses(() {
              final safeIndex = removedIndex
                  .clamp(0, sampleCourses.length)
                  .toInt();

              sampleCourses.insert(
                safeIndex,
                course.copyWith(reminderEnabled: false),
              );
            });
          },
        ),
      ),
    );
  }

  // Week 9: Long-press course menu
  Future<void> _showCourseMenu(Course course) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.star, color: Colors.amber),
                title: const Text('Toggle favourite'),
                onTap: () {
                  Navigator.pop(sheetContext, 'favorite');
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Remove'),
                onTap: () {
                  Navigator.pop(sheetContext, 'remove');
                },
              ),
            ],
          ),
        );
      },
    );

    if (!mounted) return;

    if (action == 'favorite') {
      _toggleFavorite(course);
    } else if (action == 'remove') {
      final confirmed = await _confirmRemoval(course);

      if (!mounted || !confirmed) {
        return;
      }

      _removeCourse(course);
    }
  }

  // Open course details
  Future<void> _openCourseDetails(Course course) async {
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
    );
    if (!mounted) return;
    if (result == true) {
      _removeCourse(course);
    } else if (result is Course) {
      final index = sampleCourses.indexOf(course);
      if (index == -1) return;
      if (sampleCourses.any(
        (c) =>
            c != course &&
            c.code.trim().toUpperCase() == result.code.trim().toUpperCase(),
      )) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Course code already exists')),
        );
        return;
      }
      // Preserve existing enrolment and time; cancel outdated reminder on edit.
      _changeCourses(() {
        sampleCourses[index] = result.copyWith(
          enrolled: course.enrolled,
          classTime: course.classTime,
          reminderEnabled: false,
        );
      });
      if (course.reminderEnabled) {
        unawaited(_cancelCourseReminder(course));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Course updated. Enable its reminder again.'),
          ),
        );
      }
    }
  }

  // Add new course
  Future<void> _showAddCourseDialog() async {
    final codeController = TextEditingController();
    final nameController = TextEditingController();
    final creditController = TextEditingController();
    final dayController = TextEditingController();

    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add New Course'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: codeController,
                    decoration: const InputDecoration(
                      labelText: 'Course Code',
                      prefixIcon: Icon(Icons.code),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter course code';
                      }

                      if (sampleCourses.any(
                        (course) =>
                            course.code.toUpperCase() ==
                            value.trim().toUpperCase(),
                      )) {
                        return 'Course code already exists';
                      }

                      return null;
                    },
                  ),
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Course Name',
                      prefixIcon: Icon(Icons.book),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter course name';
                      }

                      return null;
                    },
                  ),
                  TextFormField(
                    controller: creditController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Credit Hours',
                      prefixIcon: Icon(Icons.access_time),
                    ),
                    validator: (value) {
                      final number = int.tryParse(value?.trim() ?? '');

                      if (number == null || number <= 0) {
                        return 'Enter valid credit hours';
                      }

                      return null;
                    },
                  ),
                  TextFormField(
                    controller: dayController,
                    decoration: const InputDecoration(
                      labelText: 'Day',
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a day';
                      }

                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  _changeCourses(() {
                    sampleCourses.add(
                      Course(
                        codeController.text.trim(),
                        nameController.text.trim(),
                        int.parse(creditController.text.trim()),
                        dayController.text.trim(),
                        Icons.book,
                      ),
                    );
                  });

                  Navigator.pop(dialogContext);

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Course added successfully!')),
                  );
                }
              },
              child: const Text('Add Course'),
            ),
          ],
        );
      },
    );

    // Release controllers after the dialog closes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      codeController.dispose();
      nameController.dispose();
      creditController.dispose();
      dayController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingCourses) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Courses')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_courseLoadError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Courses')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Could not load courses: $_courseLoadError'),
              FilledButton(onPressed: _loadCourses, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    final totalCh = sampleCourses.fold<int>(
      0,
      (total, course) => total + course.creditHours,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.star_outline),
            tooltip: 'Clear All Favourites',
            onPressed: _clearFavourites,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Course',
            onPressed: _showAddCourseDialog,
          ),
          IconButton(
            icon: Icon(_isGrid ? Icons.list : Icons.grid_on),
            tooltip: _isGrid ? 'List View' : 'Grid View',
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${sampleCourses.length} courses · $totalCh credit hours',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: sampleCourses.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.menu_book_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No courses — add one below',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Add a course to start managing your schedule.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _showAddCourseDialog,
                            icon: const Icon(Icons.add),
                            label: const Text('Add Course'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _isGrid
                // Grid view
                ? GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                    itemCount: sampleCourses.length,
                    itemBuilder: (context, index) {
                      final course = sampleCourses[index];

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  _reminderButton(course),
                                  IconButton(
                                    icon: Icon(
                                      course.isFavorite
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: course.isFavorite
                                          ? Colors.amber
                                          : Colors.grey,
                                    ),
                                    onPressed: () {
                                      _toggleFavorite(course);
                                    },
                                  ),
                                ],
                              ),
                              Icon(course.icon, size: 36),
                              const SizedBox(height: 8),
                              Text(
                                course.code,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(course.name, textAlign: TextAlign.center),
                              const SizedBox(height: 4),
                              Text('${course.creditHours} CH'),
                              Text(
                                '${course.day} · ${course.classTime.format(context)}',
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  )
                // List view
                : ListView.builder(
                    itemCount: sampleCourses.length,
                    itemBuilder: (context, index) {
                      final course = sampleCourses[index];

                      // Week 9: Swipe removal is available
                      // only in list view, not grid view.
                      return Dismissible(
                        key: ValueKey(course.code),
                        direction: DismissDirection.endToStart,

                        background: Container(
                          color: Colors.red.shade400,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),

                        // Confirm enrolled course removal
                        confirmDismiss: (_) {
                          return _confirmRemoval(course);
                        },

                        // Remove course and show Undo
                        onDismissed: (_) {
                          _removeCourse(course);
                        },

                        child: ListTile(
                          tileColor: index.isOdd
                              ? Colors.black.withValues(alpha: 0.03)
                              : null,

                          leading: CircleAvatar(
                            child: course.enrolled
                                ? const Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                  )
                                : Icon(course.icon),
                          ),

                          title: Text(
                            '${course.code} · ${course.creditHours} CH',
                          ),

                          subtitle: Text(
                            '${course.name} · ${course.day} · '
                            '${course.classTime.format(context)}',
                          ),

                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _reminderButton(course),
                              IconButton(
                                icon: Icon(
                                  course.isFavorite
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: course.isFavorite
                                      ? Colors.amber
                                      : Colors.grey,
                                ),
                                onPressed: () {
                                  _toggleFavorite(course);
                                },
                              ),
                            ],
                          ),

                          // Week 9: Long-press gesture
                          onLongPress: () {
                            _showCourseMenu(course);
                          },

                          // Normal tap opens course details
                          onTap: () {
                            _openCourseDetails(course);
                          },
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
