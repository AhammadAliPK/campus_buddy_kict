# campus_buddy_kict

A new Flutter project.

## Known limitations

- **Class and prayer reminders may not arrive after the app is swiped away.**
  Reminders are local notifications scheduled on the phone. Some Android
  phones (e.g. Xiaomi, Huawei) run aggressive task killers that cancel them
  when the app is removed from recent apps. Production apps add background
  workarounds; this is a teaching app, so the limitation is documented here
  instead. If a reminder is missed, open the app and turn the bell on again.
- **Reminder times on Android are approximate.** Reminders use inexact
  scheduling to save battery, so one can arrive a few minutes late.
- **The profile photo is lost on restart.** Only the picked file's path is
  kept while the app is running; nothing is saved to permanent storage yet.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
