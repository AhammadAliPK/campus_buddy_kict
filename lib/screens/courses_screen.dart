import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/data/courses.dart';  // brings in sampleCourses(actual data) from data/courses.dart
import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/add_course_dialog.dart';  // so this file knows AddCourseDialog
import 'package:campus_buddy_kict/screens/course_detail_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';   // so this screen can call ReminderService.schedule and ReminderService.cancel

class CoursesScreen extends StatefulWidget {           // a screen that doesn't remember anything (yet)
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  bool _isGrid = false; // remembers which view is on. false = list (the start). _ = private to this file
  late List<Course> _courses;
  // the screen's OWN list of courses. late = "I promise to fill it before it's used"

  static const _dayOrder = {             // moved here from build (your Week 4 sort)
    'Monday': 1, 'Tuesday': 2, 'Wednesday': 3,
    'Thursday': 4, 'Friday': 5, 'Saturday': 6, 'Sunday': 7,
  };
  bool _favOnly = false;     // HW3: is the "★ Favourites only" chip on? Starts off
  String? _dayFilter;        // HW1: which day to show. ? = can be null. null = ALL days


  @override
  void initState() {                     // runs ONCE, when the screen is first created
    super.initState();
    _courses = List.of(sampleCourses);   // make an editable COPY of the frozen const list
    _courses.sort((a, b) => _dayOrder[a.day]!.compareTo(_dayOrder[b.day]!)); // sort it once
  }

void _toggleFavorite(int index) {
  setState(() {                           // data changes → redraw
    _courses[index] =                     // put back at the same position...
        _courses[index].copyWith(isFavorite: !_courses[index].isFavorite);
        // ...a copy of this course with the star flipped (! = opposite)
  });
}

  void _toggleEnrolled(int index) {               // same idea as the star
    setState(() {
      _courses[index] = _courses[index].copyWith(
        enrolled: !_courses[index].enrolled,      // flip enrolled
      );
    });
  }

  Future<void> _addCourse() async {               // async = can pause and wait
    final course = await showDialog<Course>(      // open popup, WAIT for a Course (or null)
      context: context,
      builder: (_) => AddCourseDialog(
        existingCodes: _courses.map((c) => c.code).toList(), // list of every current code
      ),
    );
    if (course == null) return;                   // Cancel → do nothing
    setState(() {
      _courses.add(course);                       // add the new course to the list
      _courses.sort((a, b) => _dayOrder[a.day]!.compareTo(_dayOrder[b.day]!));
    });
  }

  Future<void> _confirmRemove(Course course) async {  // async = can wait for the popup
    final yes = await showDialog<bool>(               // open popup, WAIT for true/false
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove course?'),
        content: Text('Remove ${course.code} from your list?'), // shows which course
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),     // close, answer = NO
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),      // close, answer = YES
            child: const Text('Remove'),
          ),
          IconButton(
            icon: const Icon(Icons.star_outline),
            tooltip: 'Clear all favourites',
            onPressed: _clearFavourites,
          ),
        ],
      ),
    );
    if (yes == true) {                                // only if Remove was pressed
      setState(() => _courses.remove(course));        // take it out of the list → redraw
    }
  }  

    Future<void> _clearFavourites() async {
      final yes = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            builder: (_) => const ConfirmScreen(message: 'Clear all favourites?')),
      );
      if (yes == true) {
        setState(() {
          _courses = _courses.map((c) => c.copyWith(isFavorite: false)).toList();
          // every course → a copy with the star OFF
        });
      }
    }

  // Monday 09:00, asked Monday 08:00   -> today 09:00            (class still ahead)
  // Monday 09:00, asked Monday 10:00   -> next Monday 09:00      (already passed, so wait a week)
  // Thursday 14:00, asked Monday 08:00 -> this Thursday 14:00    (later in same week)
  DateTime _nextOccurrence(String day, String time) {               // returns the next real date and time of this class, e.g. day = 'Tuesday', time = '15:30–16:50'
    const days = {                                                  // a lookup table: day name → number, because Dart compares weekdays as numbers, not words
      'Monday': DateTime.monday,                                    // 1
      'Tuesday': DateTime.tuesday,                                  // 2
      'Wednesday': DateTime.wednesday,                              // 3
      'Thursday': DateTime.thursday,                                // 4
      'Friday': DateTime.friday,                                    // 5
      'Saturday': DateTime.saturday,                                // 6
      'Sunday': DateTime.sunday,                                    // 7
    };                                                             
    final start = time.split('–').first.trim();                     // '15:30–16:50' → '15:30'
    final parts = start.split(':');                                 // '15:30' → ['15', '30'], hour and minute separate
    final now = DateTime.now();                                     // current date and time, to compare with
    final target = days[day]!;                                      // the class's day number, e.g. 'Tuesday' → 2. ! = we're sure the day is in the table
    final daysAhead = (target - now.weekday + 7) % 7;               // how many days until that day: 0 = today, 1 = tomorrow, up to 6
    var when = DateTime(now.year, now.month, now.day + daysAhead,   
        int.parse(parts[0]), int.parse(parts[1]));                  
    if (!when.isAfter(now)) when = when.add(const Duration(days: 7)); // only true if the class is today but already passed, so move it to next week
    return when;                                                    // give back the final date and time
  }                                                                                                                      

  @override
  Widget build(BuildContext context) {       // build = "draw this screen"
    int totalCh = 0;                         //  "totalCh starts at 0. Walk through every course c in the list. Add its creditHours to totalCh." After the loop, totalCh holds the answer
    for (final c in _courses) {              // go through every course, one by one, calling it c
      totalCh = totalCh + c.creditHours;     // add that course's credit hours to the counter
    }                                        // after the loop, totalCh = total credit hours
    final enrolledCh = _courses
        .where((c) => c.enrolled)                 // keep only enrolled courses
        .fold<int>(0, (sum, c) => sum + c.creditHours); // add their hours, starting at 0
    final shown = _courses.where((c) {               // keep only the courses that pass:
      if (_favOnly && !c.isFavorite) return false;   // chip on but not starred → hide
      if (_dayFilter != null && c.day != _dayFilter) return false; // wrong day → hide
      return true;                                   // passed both checks → show
    }).toList();

    return Scaffold(                         // ready-made screen: top bar + body
      appBar: AppBar(
        title: const Text('My Courses'),      // title in the top bar
        actions: [                           // buttons on the right of the top bar
          IconButton(
            icon: _isGrid ? const Icon(Icons.grid_on) : const Icon(Icons.list), // icon changes with the view
            tooltip: 'Grid view',
            onPressed: () => setState(() => _isGrid = !_isGrid),
            // ! means "opposite": true becomes false, false becomes true
            // setState = "I changed something I remember, redraw the screen"
          ),
          IconButton(
            icon: const Icon(Icons.add),     // the + icon
            onPressed: _addCourse,       // no brackets = "call this LATER, when tapped"
          ),
        ],
      ),
      body: Column(                           // stack things top to bottom
  children: [
    Card(                               // a white box with a shadow
      margin: const EdgeInsets.all(12), // space outside the card
      child: Padding(
        padding: const EdgeInsets.all(12), // space inside the card
        child: Text(
            '${_courses.length} courses · $totalCh credit hours\n'  // \n = new line
            'Enrolled: $enrolledCh CH'),                            // second line
      ),
    ),
    SingleChildScrollView(                       // lets the chips scroll sideways if too wide
      scrollDirection: Axis.horizontal,          // scroll left-right, not up-down
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(                                // chips side by side
        children: [
          FilterChip(                            // HW3: an on/off chip
            label: const Text('★ Favourites only'),
            selected: _favOnly,                  // looks "on" when _favOnly is true
            onSelected: (v) => setState(() => _favOnly = v), // tapped → store new value
          ),
          const SizedBox(width: 8),              // gap
          for (final d in const [null, 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'])
            // HW1: make ONE chip per item in this list (null = "All")
            Padding(
              padding: const EdgeInsets.only(right: 6), // small gap after each chip
              child: ChoiceChip(                 // pick-one chip (like a radio button)
                label: Text(d == null ? 'All' : d.substring(0, 3)), // 'All', 'Mon', 'Tue'...
                selected: _dayFilter == d,       // highlighted if it's the current choice
                onSelected: (_) => setState(() => _dayFilter = d), // tap → choose this day
              ),
            ),
        ],
      ),
    ),
    Expanded(                                               // "list, take ALL the remaining height"
      child: _isGrid                        // grid mode on?
      ? GridView.builder(               // YES → show a grid
      padding: const EdgeInsets.all(8),
      gridDelegate: 
      const SliverGridDelegateWithFixedCrossAxisCount( // grid layout rules:
      crossAxisCount: 2,          // 2 cards per row
      mainAxisSpacing: 8,         // gap between rows
      crossAxisSpacing: 8,        // gap between columns
      ),
      itemCount: shown.length, // one card per course
      itemBuilder: (context, index) {  // builds each card
        final course = shown[index];
        return Card(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center, // centre vertically
              children: [
                Icon(course.icon, size: 40),  // big icon
                const SizedBox(height: 8),    // small gap
                Text(course.code,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold)), // bold code
                Text(course.name,
                    textAlign: TextAlign.center,
                    maxLines: 1,                       // one line only
                    overflow: TextOverflow.ellipsis),  // too long → '...'
              ],
            ),
          ),
        );
      },
    )
     : shown.isEmpty
         ? const Center(child: Text('No classes! Alhamdulillah :)'))
         : ReorderableListView.builder(    // a scrolling list that builds rows on demand
        padding: const EdgeInsets.symmetric(vertical: 8), // space above and below the list
        itemCount: shown.length,        // how many rows = how many courses
        itemBuilder: (context, index) {         // runs once per row; index = 0, 1, 2...
          final course = shown[index];  // pick the course for this row
          return Dismissible(                         // Dismissable means the row can be swiped away.
            key: ValueKey(course.code),               // Flutter tracks THIS row by its course code. Without it, red error appears (key is required).
                                                      // If using ValueKey(index): the WRONG row can disappear, because indexes shift after a removal.
            direction: DismissDirection.endToStart,    // only a right (end) → left (start) swipe works. If not, both directions delete, easy to do by accident.
            background: Container(                     // Container shows behind the row while you swipe.\
              color: Colors.red.shade400,            // the red panel
              alignment: Alignment.centerRight,        // the icon sits on the right side
              padding: const EdgeInsets.only(right: 24),
              child: const Icon(Icons.delete, color: Colors.white),  // the bin icon colored white
            ),
            confirmDismiss: (_) async {           // confirmDismiss lets your app confirm or cancel a swipe-to-dismiss gesture before the item is actually removed.
            if (!course.enrolled) {
              return true;                        // not enrolled -> just remove it
                                                  // true → the removal goes ahead → onDismissed runs.
            }
            return await showDialog<bool>(        // an enrolled course → a dialog appears and waits.
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Remove enrolled course?'),
                    content: Text('${course.code} is enrolled — remove anyway?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),               //answer false → the row SNAPS BACK.
                        child: const Text('Keep'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),                // answer true → the row is removed.
                        child: const Text('Remove'),
                      ),
                    ],
                  ),
                ) ??
                false;        // dialog closed by tapping outside -> treat as "Keep"
                              // tapping outside gives null → turned into false → the row snaps back.
            },
            onDismissed: (_) {
              final removed = _courses.removeAt(index);         // remember WHAT you removed (removes & keeps a copy in `removed`)
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(  // a message bar at the bottom.
                content: Text('${removed.code} removed'),           // e.g. "CSCI 1301 removed"
                action: SnackBarAction(                             // adds a tappable button inside the SnackBar. Without it, a message only, no undo.
                  label: 'UNDO',
                  onPressed: () => setState(() => _courses.insert(index, removed)),         // the course is put back at the SAME position.
                ),
              ));
            },
            child: ListTile(                       // a standard row: left icon, texts, right text
              leading: CircleAvatar(               // round circle on the left
                backgroundColor: Theme.of(context).colorScheme.primaryContainer, // light teal
                child: Icon(
                  course.enrolled ? Icons.check_circle : course.icon,  // if enrolled → show tick icon
                  color: course.enrolled
                      ? Colors.green                                    // enrolled → green
                      : Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
              title: Text(course.code),           // big text: 'CSCI 4311'
              subtitle: Text(
                  '${course.name}\n'                         // line 1: the course name
                  '${course.day.substring(0, 3)} · ${course.time}\n'  // line 2: 'Mon · 09:00–10:30'
                  '${course.venue} · ${course.instructor ?? 'TBA'}'),  // e.g. 'Lab 1 · TBA'
                  // \n = new line. substring(0, 3) = first 3 letters: 'Monday' → 'Mon'
              isThreeLine: true,                             // give the row room for 2 subtitle lines
                trailing: Row(                                    
                  mainAxisSize: MainAxisSize.min,                 // Row only as wide as its 2 icons, so the course title doesn't get squashed
                  children: [
                    IconButton(                                  
                      icon: Icon(course.reminderOn
                          ? Icons.notifications_active            // ON → filled ringing bell
                          : Icons.notifications_none),            // OFF → outline bell
                      onPressed: () async {                                       // runs when the bell is tapped
                        if (course.reminderOn) {                                  // bell ON → turn it off
                          await ReminderService.cancel(course.code.hashCode);     // remove the planned notification (same id as when scheduled)
                        } else {                                                  // bell OFF → turn it on
                          final when = _nextOccurrence(course.day, course.time)   // next class date and time
                              .subtract(const Duration(minutes: 15));            // minus 15 minutes = reminder time
                          await ReminderService.schedule(
                            course.code.hashCode,   // stable id per course       // 'CSCI 4311' → always the same number, so cancel() can find it
                            course.code,                                          
                            '${course.name} starts in 15 minutes',               
                            when,                                                 // when to show it
                          );
                        }
                        setState(() => _courses[index] =                          // redraw after replacing this course…
                            _courses[index].copyWith(reminderOn: !course.reminderOn)); // …with a copy whose bell is flipped
                      },
                    ),
                    IconButton(                                  
                      icon: Icon(
                        course.isFavorite                 // is this course starred?
                            ? Icons.star                  //   yes → filled star
                            : Icons.star_border,          //   no  → outline only
                        color: course.isFavorite ? Colors.amber : null, // gold if starred
                      ),
                      onPressed: () => _toggleFavorite(_courses.indexOf(course)),
                      // indexOf = "find where THIS course sits in the real list"
                    ),
                  ],
                ),
              tileColor: index.isOdd
                  ? Colors.black.withValues(alpha: 0.03)
                  : null,            
              onTap: () async {
                final removed = await Navigator.push<bool>(   // open page, WAIT for answer
                  context,
                  MaterialPageRoute(
                    builder: (_) => CourseDetailScreen(course: _courses[index]),
                  ),
                );
                if (removed == true) {                        // only when Remove was pressed
                  setState(() => _courses.removeAt(index));   // remove that row → redraw
                }
              },                              // tap a row → grey message pops up at the bottom
              onLongPress: () => showModalBottomSheet( // a menu slides up from the bottom edge when long pressing a row
                context: context,
                builder: (context) => SafeArea(        // SafeArea keeps the menu above the phone's bottom bar (the 3 buttons).
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                                                      // MainAxisSize.min → the menu hugs its 2 items. Without it, the sheet stretches and takes a lot of empty space.
                    ListTile(
                      leading: const Icon(Icons.star),
                      title: const Text('Toggle favourite'),
                      onTap: () {
                        _toggleFavorite(index);        // RUNS: the star flips for this course.
                        Navigator.pop(context);        // close the menu
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.delete),
                      title: const Text('Remove'),
                      onTap: () {
                        _courses.removeAt(index);      // RUNS: the course is removed from the data.
                        setState(() {});               // RUNS: redraw → the row disappears. Without it, the data changes but the row stays visible.
                        Navigator.pop(context);        // close the menu
                      },
                    ),
                  ]),
                ),
              ),
            ),
          );
          
          
        },
        onReorderItem: (oldIndex, newIndex) {    // after you drop a dragged row.
          setState(() {
            final moved = _courses.removeAt(oldIndex);  // take the row out of its old spot.
            _courses.insert(newIndex, moved);           // put it in the new spot.
          });                                    // WITHOUT setState: the row jumps back after dropping.
        },
      ),
    ),
  ],
),
    );
  }
}