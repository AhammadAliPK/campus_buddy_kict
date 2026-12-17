import 'package:shared_preferences/shared_preferences.dart';

/// Persistent set of course codes whose reminders are switched on.
abstract class ReminderPreferences {
  Future<Set<String>> loadEnabledCodes();
  Future<void> saveEnabledCodes(Set<String> codes);
}

class SharedPreferencesReminderPreferences implements ReminderPreferences {
  static const _key = 'reminder_enabled_course_codes';

  @override
  Future<Set<String>> loadEnabledCodes() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? const <String>[]).toSet();
  }

  @override
  Future<void> saveEnabledCodes(Set<String> codes) async {
    final prefs = await SharedPreferences.getInstance();
    final sorted = codes.toList()..sort();
    await prefs.setStringList(_key, sorted);
  }
}
