import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  final _player = AudioPlayer();
  late Future<PrayerTimes> _future;
  bool _fajrReminderOn = false;

  int _minutesAfterMidnight(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  int _nextPrayerIndex(PrayerTimes times, DateTime now) {
    final prayerTimes = [
      times.fajr,
      times.sunrise,
      times.dhuhr,
      times.asr,
      times.maghrib,
      times.isha,
    ];
    final nowMinutes = now.hour * 60 + now.minute;

    for (var index = 0; index < prayerTimes.length; index++) {
      if (_minutesAfterMidnight(prayerTimes[index]) > nowMinutes) {
        return index;
      }
    }

    return 0;
  }

  String _nextPrayerCountdown(PrayerTimes times, DateTime now) {
    final prayerNames = ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
    final prayerTimes = [
      times.fajr,
      times.sunrise,
      times.dhuhr,
      times.asr,
      times.maghrib,
      times.isha,
    ];
    final nextIndex = _nextPrayerIndex(times, now);
    var minutesUntil =
        _minutesAfterMidnight(prayerTimes[nextIndex]) -
        (now.hour * 60 + now.minute);
    if (minutesUntil <= 0) {
      minutesUntil += 24 * 60;
    }

    return '${prayerNames[nextIndex]} in '
        '${minutesUntil ~/ 60}h ${minutesUntil % 60}m';
  }

  Widget _prayerRow(String name, String time, IconData icon, bool isNext) {
    final tile = ListTile(
      leading: Icon(icon),
      title: Text(name),
      trailing: Text(
        time,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );

    if (!isNext) {
      return tile;
    }

    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: tile,
    );
  }

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes();
  }

  void _reload() {
    setState(() {
      _future = _service.fetchKlTimes().then((times) {
        if (mounted) {
          _player.play(AssetSource('sounds/bell.wav'));
        }
        return times;
      });
    });
  }

  Future<void> _toggleFajrReminder() async {
    if (_fajrReminderOn) {
      await ReminderService.cancel(1001);
      if (mounted) setState(() => _fajrReminderOn = false);
      return;
    }

    if (!await ReminderService.notificationsAllowed() && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enable notifications in Settings > Apps > Campus Buddy KICT > Notifications (Android) or Settings > Notifications > Campus Buddy KICT (iPhone).',
          ),
        ),
      );
      return;
    }

    final times = await _future;
    final parts = times.fajr.split(':');
    final now = DateTime.now();
    final fajr = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    await ReminderService.scheduleDaily(
      1001,
      'Fajr',
      'Fajr at ${times.fajr}',
      fajr,
    );
    if (mounted) setState(() => _fajrReminderOn = true);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<PrayerTimes>(
          future: _future,
          builder: (context, snapshot) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Prayer times · KL'),
                if (snapshot.hasData)
                  Text(
                    _nextPrayerCountdown(snapshot.data!, DateTime.now()),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            icon: Icon(
              _fajrReminderOn
                  ? Icons.notifications_active
                  : Icons.notifications_none,
            ),
            onPressed: _toggleFajrReminder,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: FutureBuilder<PrayerTimes>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wifi_off, size: 56),
                  const SizedBox(height: 12),
                  Text(
                    'Could not load times\n${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final times = snapshot.data!;
          final now = DateTime.now();
          final nextPrayerIndex = _nextPrayerIndex(times, now);
          final rows = [
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate} · Malaysia method',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (var index = 0; index < rows.length; index++)
                  _prayerRow(
                    rows[index].$1,
                    rows[index].$2,
                    rows[index].$3,
                    index == nextPrayerIndex,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
