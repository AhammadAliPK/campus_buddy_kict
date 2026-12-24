# campus_buddy_kict

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.


## Week 10 — Notifications and Multimedia

### Main Lab Features

- Local notifications using flutter_local_notifications.
- Timezone-aware scheduling using Asia/Kuala_Lumpur.
- Class reminders scheduled 15 minutes before class.
- Individual class reminder controls.
- Prayer-time audio chime using audioplayers.
- Campus video player with play, pause and progress controls.

### In-class Exercise: Weekday Correctness

1. Monday 8:00 AM, class Monday 9:00 AM:
   Reminder at Monday 8:45 AM.
2. Monday 10:00 AM, class Monday 9:00 AM:
   Reminder at next Monday 8:45 AM.
3. Monday 10:00 AM, class Wednesday 11:00 AM:
   Reminder at Wednesday 10:45 AM.

### Assignment 8

- Daily repeating Fajr notification.
- Fajr reminder toggle in the Prayer screen AppBar.
- Ability to enable and cancel the Fajr reminder.
- Permission-denied SnackBar explaining how to enable
  notifications in Android Settings.

### Optional Stretch: Camera Profile Photo

The image_picker package allows users to capture a photo
using the device camera and display it as their profile
picture.

The captured image is stored in memory using Uint8List.
It disappears after a full application restart because
permanent image storage has not been implemented.

### Known Limitations

- Android notification permission must be enabled.
- Inexact notification scheduling may cause delivery delays.
- Some Android manufacturers restrict background activity.
  Swiping the app away may prevent scheduled notifications
  from being delivered on certain devices.
- Force-stopping the application may prevent notifications.
- The Fajr reminder repeats at the time obtained when it
  is enabled. Disable and re-enable the reminder when
  the prayer time or selected city changes.
- Class reminders are scheduled for the next occurrence
  and do not automatically repeat every week.
- Class times are demonstration timetable values.
- The campus video requires an internet connection.

### Testing

- Flutter static analysis: No issues found.
- Immediate and scheduled test notifications tested.
- Class reminder delivery tested.
- Prayer audio chime tested.
- Video playback controls tested.
- Fajr reminder enable and cancel controls tested.
- Notification permission-denied handling tested.
- Camera capture and profile photo display tested.
- Profile photo reset after restart tested.
- Actual daily Fajr notification delivery is not yet verified.

## Week 11 - SQLite and Local Storage

### Features
- SQLite database for persistent local storage.
- Create, read, update, delete and search notes.
- Swipe-to-delete and pull-to-refresh for notes.
- Persistent nickname, bio and matric number.
- Persistent courses, favourites and reminder settings.
- Restore enabled course reminders on supported devices.
- Database migration preserves existing notes.
- Chrome support using sqflite_common_ffi_web.

### Testing
- Flutter analyze: No issues found.
- Notes CRUD and search tested in Chrome.
- Profile and course persistence tested.
- Saved data retained after browser refresh.
- Android scheduled notification delivery remains unverified.


## Week 12 - Firebase Authentication

### Features
- Firebase Email/Password authentication.
- Account registration and login.
- AuthGate using Firebase authentication state.
- Sign-out functionality.
- Email and password validation.
- Confirm Password validation during registration.
- Loading indicator during authentication.
- Disabled submission and mode switching while busy.
- Firebase authentication error handling.
- Persistent authentication session on Chrome.

### Assignment 9
- Confirm Password field implemented.
- Mismatched passwords rejected.
- Repeated submissions prevented while busy.
- Test-user cleanup performed through Firebase Console.

### Testing
- Registration, login and logout tested on Chrome.
- Authentication session retained after browser refresh.
- Existing Notes, Courses and Profile features tested.
- Firebase registered users verified through Firebase Console.

### Limitations
- Firebase is currently configured for web only.
- Android Firebase configuration is pending.
- SQLite data remains local to the device or browser.
- Local data is not separated by Firebase user account.
- Google Sign-In is optional and not implemented.

