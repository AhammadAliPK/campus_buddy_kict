# Campus Buddy KICT

The CSCI 4311 Mobile Application Development app, built through Weeks 4–11 of
the lab. Package name: `campus_buddy_kict` (the folder is still
`learning_steps`).

## Run it

```bash
flutter pub get
flutter run
```

Flutter 3.47.6 / Dart 3.13.5 matches the version used in class.

## What is inside

| Area | File(s) |
|---|---|
| App shell (4 tabs) | `lib/shell_screen.dart` |
| Home dashboard | `lib/screens/home_screen.dart` |
| Courses list, filters, swipe, reorder, reminders | `lib/screens/courses_screen.dart` |
| Add / edit / detail | `lib/add_course_dialog.dart`, `lib/screens/course_detail_screen.dart`, `lib/screens/edit_course_screen.dart` |
| Profile (Week 3 + Week 9 gesture) | `lib/screens/profile_screen.dart` |
| About (named route `/about`) | `lib/screens/about_screen.dart` |
| Campus links + offline map | `lib/screens/links_screen.dart` |
| Prayer times | `lib/screens/prayer_screen.dart` |
| Notes (Week 10 SQLite CRUD/search) | `lib/screens/notes_screen.dart`, `lib/screens/note_editor_screen.dart` |
| Models | `lib/models/course.dart`, `lib/models/note.dart`, `lib/models/prayer_times.dart` |
| Services | `lib/services/link_opener.dart`, `lib/services/notes_db.dart`, `lib/services/prayer_service.dart`, `lib/services/reminder_schedule.dart`, `lib/services/reminder_service.dart`, `lib/services/reminder_preferences.dart` |
| Starting data | `lib/data/courses.dart` |

Written answers for the lab exercises and homework are in
[`LAB_NOTES.md`](LAB_NOTES.md).

## Week-by-week features

- **Week 4** – `Course` model, sample timetable, list with lazy rows, summary
  card, list/grid toggle, day filter.
- **Week 5** – mutable timetable, star favourite, add-course dialog with
  validation and duplicate guard, enroll toggle, live enrolled credit hours,
  remove with confirmation.
- **Week 6** – bottom navigation shell, course detail page, edit course, About
  named route, Home dashboard, clear-favourites confirmation screen, Notes tab.
- **Week 7** – `url_launcher` + `share_plus`, campus links page, map, call,
  email, share, in-app browser switch, Android `<queries>`.
- **Week 8** – live prayer times from the AlAdhan API, loading/error/data,
  retry, next-prayer highlight, countdown, city dropdown, persisted city.
- **Week 9** – pull-to-refresh, swipe-to-delete with undo and enrolled
  confirmation, avatar double-tap ring, long-press menu, reorder mode,
  pinch-zoom offline map, pin prayer rows.
- **Week 10** – SQLite notes (`sqflite`) with add/edit form, required title
  validation, newest-first list, swipe-delete with UNDO, search, refresh, and
  loading/error/empty states.
- **Week 11** – weekly class reminders: bell toggle in every course row,
  15-minute lead time scheduled in `Asia/Kuala_Lumpur` time, Android 13+
  notification permission requested on demand, persisted enabled course codes,
  rescheduling on edit, cancel/restore on remove/UNDO, and startup cleanup of
  stale reminder codes.

## Tests

```bash
flutter analyze
flutter test
```
