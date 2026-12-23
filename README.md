# Campus Buddy KICT

A Flutter app for KICT students at IIUM: class timetable, campus links, prayer times and class reminders.

CSCI 4311 Mobile Application Development · Section 2
Aqil Hazmi · 2311655

## Features by week

| Week | What was added |
|------|----------------|
| 3 | Profile screen with nickname and bio editing |
| 4 | Course list with summary card, list/grid view, time, venue and instructor |
| 5 | Favourite star, add-course dialog with validation, enrol to count credit hours, day filter, favourites chip |
| 6 | Bottom navigation (Home, Courses, Profile), About page, course detail page |
| 7 | Campus links (portal, library, KICT, CELPAD), maps for Gombak and Kuantan, call, email, share, in-app browser switch |
| 8 | Live prayer times for Kuala Lumpur from the AlAdhan API, next prayer highlighted |
| 9 | Pull to refresh, swipe to remove with undo, long-press menu, double-tap profile ring, zoomable offline campus map |
| 10 | Class reminders 15 minutes before class, daily Fajr reminder, chime when prayer times load, campus video, profile photo from camera |
| 11 | Notes tab saved in SQLite (add, edit, swipe to delete, search), profile and courses saved in the database, course reminders restored on app start, hidden database viewer (long-press "About this app") |
| 12 | Firebase accounts: sign up with confirm password, sign in, sign out, AuthGate that protects the whole app, signed-in email on Profile |

## Running the app

```
flutter pub get
flutter run
```

Run it on a real Android phone or an emulator. Sign-in is only set up for Android, so the app does not start in Chrome.

## Packages

url_launcher, share_plus, http, flutter_local_notifications, timezone, audioplayers, video_player, image_picker, sqflite, path, firebase_core, firebase_auth

## Known limitations

- Reminders may not arrive after the app is swiped away on some phones (for example Xiaomi and Huawei), because their battery savers stop background apps.
- Android uses inexact scheduling to save battery, so a reminder can arrive a few minutes late.
- The Fajr reminder repeats at the Fajr time from the day it was set. Turn it off and on again to update it, since Fajr time shifts slightly over the weeks.
- The profile photo is not saved yet, so it resets when the app restarts. Notes, courses and profile text are saved in SQLite.
- Accounts are in the cloud but notes, courses and profile text stay on the phone, so they are shared by every account on that phone and do not follow a student to a new one.
- Class times and venues in the sample data are placeholders.
