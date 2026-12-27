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

## Known limitations

- **Class reminders (Week 10)** are local notifications scheduled 15 minutes before each class of every enrolled course, repeating weekly. Some Android phones (Xiaomi, Huawei and other OEM "task killers") stop scheduled notifications once the app is swiped away, so a reminder can go missing there. Delivery is inexact by design (no `SCHEDULE_EXACT_ALARM`), so a reminder may arrive a few minutes late.
- The profile photo picked in Week 10 is not saved; it resets when the app restarts. The nickname, bio and matric number are saved (Week 11).
