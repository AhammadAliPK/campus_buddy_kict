import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const int _fajrReminderId = 1001;

  bool _fajrReminderOn = false;

  // Replace with your live/fetched times if already wired in PrayerScreen.
  final Map<String, String> _prayerTimes = const {
    'Fajr': '05:55',
    'Syuruk': '07:15',
    'Dhuhr': '13:18',
    'Asr': '16:42',
    'Maghrib': '19:22',
    'Isha': '20:36',
  };

  Future<void> _toggleFajrReminder() async {
    final fajrTime = _prayerTimes['Fajr']!;

    if (_fajrReminderOn) {
      await ReminderService.cancel(_fajrReminderId);
      if (!mounted) return;
      setState(() => _fajrReminderOn = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily Fajr reminder turned off')),
      );
      return;
    }

    final allowed = await ReminderService.areNotificationsEnabled();
    if (!allowed) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are off. Android: Settings -> Apps -> Campus Buddy KICT -> Notifications; '
            'iPhone: Settings -> Notifications -> Campus Buddy KICT',
          ),
        ),
      );
      return;
    }

    final parts = fajrTime.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    await ReminderService.scheduleDaily(
      _fajrReminderId,
      'Prayer Reminder',
      'Fajr at $fajrTime',
      hour,
      minute,
    );
    if (!mounted) return;
    setState(() => _fajrReminderOn = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Daily Fajr reminder set for $fajrTime')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer Times'),
        actions: [
          IconButton(
            icon: Icon(
              _fajrReminderOn
                  ? Icons.notifications_active
                  : Icons.notifications_none,
            ),
            tooltip: 'Toggle daily Fajr reminder',
            onPressed: _toggleFajrReminder,
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _prayerTimes.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final entry = _prayerTimes.entries.elementAt(index);
          final isFajr = entry.key == 'Fajr';
          return ListTile(
            leading: Icon(
              isFajr ? Icons.wb_twilight : Icons.access_time,
            ),
            title: Text(entry.key),
            trailing: Text(
              entry.value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          );
        },
      ),
    );
  }
}