# CSCI 4311 — Lab notes (Weeks 4–11)

These are the written answers and homework notes for the Campus Buddy KICT
labs. The app itself is described in `README.md`.

---

## Week 4 — My Courses

**Done**

- `lib/models/course.dart` — `Course` model (code, name, credit hours, day,
  icon, plus the Week 4 homework fields `time`, `venue`, nullable
  `instructor`).
- `lib/data/courses.dart` — six real timetable entries.
- `CoursesScreen` — `ListView.builder`, lazy rows, `ListTile`, summary card,
  striped rows, stateful list/grid toggle.
- In-class exercise — a day filter is in the chip row ("All days" or a named
  day). It filters the live `_courses` list.
- Homework — each row shows `time`, `venue` and `instructor ?? 'TBA'`. The
  overflow menu has **Sort by day**, which maps day names to numbers and sorts
  `_courses` in place (the optional "brave" task).

---

## Week 5 — Add, Star & Enroll

**Done**

- `_courses = List.of(sampleCourses)` in `initState` (a real mutable copy).
- Star toggle with `copyWith(isFavorite: ...)`; gold filled star when set.
- Add Course dialog with:
  - code validator (`^[A-Z]{4}\s?\d{4}$`),
  - required name,
  - day dropdown,
  - credit-hour slider,
  - time / venue / optional instructor fields,
  - returns a `Course` through `Navigator.pop`.
- Enrolled toggle (tap the round leading icon), green tick when enrolled.
- Summary card shows total credit hours **and** enrolled credit hours.
- In-class exercise — duplicate guard: `AddCourseDialog` receives
  `existingCodes` and the code validator returns `'Already added'`.
- Homework — long-press menu to remove, favourites-only filter chip, day
  filter works on `_courses`.

---

## Week 6 — The App Shell

**Done**

- `lib/screens/` structure, `ShellScreen` with `NavigationBar` and
  `IndexedStack` (state survives tab switches).
- Course detail page with Remove (`Navigator.pop` result) and an edit pencil.
- About page opened by the named route `/about`.
- Home dashboard cards, all wired: Prayer times, Campus links, About.
- Homework — Notes tab stub; `EditCourseScreen` is pre-filled, saves by
  returning an edited `Course`; backing out returns `null` = cancel.

### In-class exercise — why Home cannot clear favourites

The favourites are stored inside `_CoursesScreenState`, which is private to
`courses_screen.dart` and is created by the `IndexedStack`. Home is a
**sibling** widget in that stack, not a parent, so it has no reference to the
Courses state and cannot call its `setState`. Sharing data between sibling
screens requires lifting the state to a common ancestor, or a state-management
solution such as `Provider` / `Riverpod` / `InheritedWidget`. To keep the
exercise working without adding a state-management package, the "clear all
favourites" button lives on the Courses tab and opens
`ClearFavouritesScreen`, which returns `true`/`false`; on `true`, Courses sets
every `isFavorite` to `false`.

---

## Week 7 — Campus Links

**Done**

- `url_launcher` and `share_plus` installed; Android `<queries>` block for
  `VIEW https` and `SEND` added.
- `LinkOpener.open()` service with error logging and a `LaunchMode` argument.
- Links page: IIUM portal, IIUM website, Library, KICT, CELPAD; Gombak and
  Kuantan maps; phone hotline; prefilled advisor email with matric number;
  share.
- Home share button.
- Homework — Kuantan map entry, CELPAD link, "Open websites in-app" switch
  (`LaunchMode.inAppBrowserView` when on, `externalApplication` when off),
  matric number URL-encoded in the mail body.

### In-class exercise — malfunction report

With the emulator's network type set to **No network**:

1. The four website links still *launch* — `url_launcher` simply hands the
   `https:` URI to the browser. The browser itself then shows its own offline
   error page; the app does not crash and no SnackBar appears, because opening
   the browser succeeded.
2. The map, dialer and mail still work because they are apps on the device,
   not internet services. The map may show cached tiles; `tel:` opens the
   dialer and `mailto:` opens the mail composer with the fields prefilled.
3. The two groups differ because `url_launcher` only checks that *some app can
   handle the scheme* — it cannot know whether that app has connectivity.
   The place to guard is before showing/opening web links: check connectivity
   (for example with `connectivity_plus`) or handle the browser's failure and
   show an offline message. That is next week's topic.

---

## Week 8 — Live Prayer Times

**Done**

- `http` installed.
- `PrayerTimes` model + `fromJson` (strips `" (MYT)"`, missing keys become
  `'—'`).
- `PrayerService` with a 10-second timeout.
- `PrayerScreen` with `FutureBuilder`: spinner, friendly error + Retry, data
  list. The future lives in a field, created in `initState`.
- Home card wired.
- Next prayer highlighted with `primaryContainer`, plus
  "Asr in 2h 15m" countdown.
- Homework — city dropdown (KL, Kuantan, Penang, Johor Bahru); Imsak and
  Sunset rows; chosen city persisted with `shared_preferences`.

### In-class exercise — `hijriCalendarByCity` one-day factory

One possible implementation of the exercise (the gregorian part of one day):

```dart
class HijriDay {
  final String date;
  final String weekday;
  final String month;
  final String year;

  const HijriDay({
    required this.date,
    required this.weekday,
    required this.month,
    required this.year,
  });

  factory HijriDay.fromJson(Map<String, dynamic> gregorian) {
    final weekday = gregorian['weekday'] as Map<String, dynamic>?;
    final month = gregorian['month'] as Map<String, dynamic>?;
    return HijriDay(
      date: gregorian['date'] as String? ?? '—',
      weekday: weekday?['en'] as String? ?? '—',
      month: month?['en'] as String? ?? '—',
      year: gregorian['year'] as String? ?? '—',
    );
  }
}
```

The `as Map<String, dynamic>?` + `?['en']` + `?? '—'` chain means a missing
`weekday` object cannot crash the factory — it falls back to a dash.

---

## Week 9 — Swipe, Refresh & Zoom

**Done**

- `RefreshIndicator` around the prayer list; the date/city header moved inside
  the `ListView`; `onRefresh` reloads and awaits the future.
- `Dismissible` swipe-to-delete with `ValueKey(course.code)`, red background,
  enrolled-course confirmation, and UNDO SnackBar.
- Avatar double-tap cycles teal → amber → purple with `% 3`.
- Long-press course row opens a modal bottom sheet (favourite / remove).
- `assets/campus_map.png` plus `InteractiveViewer` map viewer with a
  "Reset zoom" button.
- Homework — swipe a prayer row right to pin it at the top; empty timetable
  state with an Add button.

### In-class exercise — reorder

`ReorderableListView.builder` is implemented in a separate **Reorder mode**
(app-bar swap icon) instead of the normal list. It uses `ValueKey(course.code)`
as required.

**Does drag-to-reorder conflict with the long-press bottom sheet?** Yes —
`ReorderableListView` starts a drag on long-press, and the row also listens for
long-press to open the menu, so both want the same gesture. That is why
reordering is a separate mode: normal mode keeps swipe-delete and the
long-press menu, and reorder mode temporarily disables them. Swipe-delete also
fights reordering for the same reason, which the separate mode avoids.

### Homework — user test

The lab asks for notes from watching a classmate. That needs a live session;
the checklist to record is:

| Task | Where they hesitated | What they said | Fix idea |
|---|---|---|---|
| Remove least favourite course | | | |
| Refresh prayer times | | | |

Record the real observations during the lab session and attach them here.

---

## Week 10 — SQLite Notes

**Done**

- `sqflite` and `path` added for the on-device database;
  `sqflite_common_ffi` added as a dev dependency so database tests run on the
  desktop test runner.
- `lib/models/note.dart` — `Note` model (`id`, `title`, `body`, `updatedAt`)
  with `fromRow` / `toRow` mapping and `copyWith`.
- `lib/services/notes_db.dart` — small `NotesStore` contract plus the
  `NotesDb` singleton. One shared open future prevents two simultaneous opens,
  and a failed open is cleared so Retry can try again. Schema:

  ```sql
  CREATE TABLE notes (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )
  ```

  `listAll` returns newest first (`updated_at DESC, id DESC`); `insert`,
  `update`, `delete` are parameterised; `search` matches title or body with
  `LIKE`, escaping `%`, `_` and `\` so they are treated as literal characters.
- `lib/screens/note_editor_screen.dart` — add/edit form with a required title
  validator, multiline body, save errors shown in a SnackBar, and `true`
  popped back after a successful save.
- `lib/screens/notes_screen.dart` — replaced the Week 6 placeholder with:
  loading/error/empty states, note cards, add FAB, tap-to-edit, swipe-delete
  with UNDO (the note is re-inserted with its original id), search with clear
  button, refresh button and pull-to-refresh.

### Testing notes

- `NotesDb.forTesting(factory, path)` opens an isolated in-memory database, so
  `test/notes_test.dart` tests real SQLite CRUD, ordering, case-insensitive
  search and literal `%` handling through `sqflite_common_ffi`.
- Widget tests inject `FakeNotesStore` to cover empty state, title validation,
  add/edit, swipe-delete with UNDO, search/clear and load-error retry.

---

## Week 11 — Recurring Class Reminders

**Done**

- `flutter_local_notifications` and `timezone` added; Android and iOS
  notification setup wired.
- `lib/models/course.dart` — added `reminderOn` (default `false`), preserved by
  `copyWith`.
- `lib/services/reminder_schedule.dart` — pure scheduling helpers:
  - `parseCourseStartTime` parses `09:00–10:30`, `9:05 - 10:30` or `09:00`
    and rejects missing/malformed ranges or an end at/before the start.
  - `parseCourseWeekday` maps day names case-insensitively to
    `DateTime.monday`…`DateTime.sunday`.
  - `reminderOccurrenceFor` computes the next occurrence 15 minutes before
    class start (`defaultReminderLeadTime`). If today's reminder time is
    already past, it rolls to next week; a class still in the future but
    within 15 minutes sets `startsSoon` so the UI explains that the reminder
    is scheduled for next week.
  - Occurrences are timezone-free UTC wall-clock markers; `ReminderService`
    copies their fields into `Asia/Kuala_Lumpur` time so scheduling does not
    depend on the host timezone.
  - `reminderNotificationId` uses FNV-1a on the normalized course code to
    produce a stable positive 31-bit notification id, avoiding
    `String.hashCode`'s cross-run instability.
- `lib/services/reminder_service.dart` — `ReminderScheduler` abstraction and
  `ReminderService` singleton. Initializes the plugin and timezone database
  lazily with permission prompts disabled at init; requests Android 13+
  notification permission (and iOS/macOS permission) only when the user
  enables a reminder. Schedules a weekly `zonedSchedule` with
  `DateTimeComponents.dayOfWeekAndTime` using an inexact allow-while-idle
  alarm, and supports cancellation by id.
- `lib/services/reminder_preferences.dart` — `ReminderPreferences` abstraction
  backed by `SharedPreferences`, storing the sorted set of enabled course codes.
- `lib/screens/courses_screen.dart` — bell toggle in each course row with a
  busy spinner while scheduling/cancelling; enable flow checks valid start time
  before asking permission, handles denial/scheduling failures with SnackBars,
  persists enabled codes (warning if persistence fails), and restores enabled
  reminders at startup while cancelling and dropping stale codes for removed
  or invalid courses. Editing a course with a reminder cancels the old id and
  reschedules (or turns the reminder off if the new time is invalid); removing
  a course cancels and persists, and UNDO restores and reschedules. Tests can
  inject fake scheduler/preferences/clock.
- Android setup:
  - `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED` permissions plus the
    plugin's scheduled-notification and boot receivers in
    `AndroidManifest.xml`.
  - Core library desugaring (`desugar_jdk_libs:2.1.4`), `multiDexEnabled`,
    and `compileSdk = 37` in `android/app/build.gradle.kts`.
  - AGP upgraded to `9.1.1` with built-in Kotlin
    (`android.builtInKotlin=true`); `org.jetbrains.kotlin.android` `2.3.21`
    is declared `apply false` in `settings.gradle.kts` so Flutter's plugin
    version check sees a supported KGP while AGP 9 supplies Kotlin itself.
- iOS setup: `AppDelegate.swift` imports `UserNotifications` and sets
  `UNUserNotificationCenter.current().delegate` so foreground notifications
  are shown.

### Testing notes

- `test/reminder_schedule_test.dart` unit-tests time/day parsing, the
  15-minute lead time, rolling to next week, the `startsSoon` boundary,
  cross-midnight reminders, invalid input handling and stable notification ids.
- `test/courses_reminder_test.dart` injects `FakeReminderScheduler`,
  `FakeReminderPreferences` and a fixed clock to cover enable/disable,
  permission denial, invalid start times, restored reminders, stale-code
  startup cleanup, remove/UNDO cancel-and-reschedule, edit rescheduling,
  scheduling failures and preference save/load failures.

---

## Verification performed

- `flutter analyze` — no issues.
- `flutter test` — all tests pass (courses, shell, prayer parsing, notes model,
  SQLite CRUD/search, notes UI, reminder scheduling and reminder UI).
- `flutter build apk --debug` — succeeds.
- Manual device-only checks still to confirm on your emulator/phone: browser,
  dialer, mail, share sheet, real network-off error path, the map app, and
  real delivered notifications (including after a device reboot).
