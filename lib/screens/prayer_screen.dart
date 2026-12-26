import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:flutter/foundation.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  final _player = AudioPlayer();
  late Future<PrayerTimes> _future;

  // Week 10 Homework 1: Daily Fajr reminder
  bool _fajrReminderOn = false;
  static const int _fajrReminderId = 1001;

  // Homework 1: City selection
  String _city = 'Kuala Lumpur';

  final _cities = [
    'Kuala Lumpur',
    'Shah Alam',
    'Kuala Terengganu',
  ];

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_city);
  }

  void _reload() => setState(() {
    _future = _service.fetchTimes(_city).then((times) async {
      if (mounted) {
        await _player.play(AssetSource('sounds/bell.mp3'));
      }
      return times;
    });
  });

  // Week 10 Homework 1: Toggle daily Fajr reminder
  Future<void> _toggleFajrReminder() async {
    if (_fajrReminderOn) {
      await ReminderService.cancel(_fajrReminderId);

      if (!mounted) return;

      setState(() => _fajrReminderOn = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Daily Fajr reminder disabled'),
        ),
      );

    } else {
      try {
        // Homework 2: Check notification permission
        final allowed = await ReminderService.hasPermission();

        if (!mounted) return;

        if (!allowed) {
          final settingsPath =
          defaultTargetPlatform == TargetPlatform.iOS
              ? 'Settings → Notifications → Campus Buddy KICT'
              : 'Settings → Apps → Campus Buddy KICT → Notifications';

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Notifications are disabled. Enable them in $settingsPath.',
              ),
              duration: const Duration(seconds: 5),
            ),
          );

          return;
        }

        final times = await _future;

        final parts = times.fajr.split(':');
        final now = DateTime.now();

        final when = DateTime(
          now.year,
          now.month,
          now.day,
          int.parse(parts[0]),
          int.parse(parts[1]),
        );

        await ReminderService.init();

        await ReminderService.scheduleDaily(
          _fajrReminderId,
          'Prayer reminder',
          'Fajr at ${times.fajr}',
          when,
        );

        if (!mounted) return;

        setState(() => _fajrReminderOn = true);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Daily Fajr reminder enabled at ${times.fajr}',
            ),
          ),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not schedule Fajr reminder'),
          ),
        );
      }
    }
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
        title: Text('Prayer times · $_city'),
        actions: [
          // Week 10 Homework 1: Fajr reminder button
          IconButton(
            icon: Icon(
              _fajrReminderOn
                  ? Icons.notifications_active
                  : Icons.notifications_off,
            ),
            tooltip: 'Daily Fajr reminder',
            onPressed: _toggleFajrReminder,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
        ],
      ),
      body: Column(
        children: [
          // Homework 1: City dropdown
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButton<String>(
              value: _city,
              isExpanded: true,
              items: [
                for (final city in _cities)
                  DropdownMenuItem(
                    value: city,
                    child: Text(city),
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _city = value;
                  _future = _service.fetchTimes(_city);
                });
              },
            ),
          ),

          Expanded(
            child: FutureBuilder<PrayerTimes>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState !=
                    ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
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

                final rows = [
                  ('Imsak', times.imsak, Icons.nightlight),
                  ('Fajr', times.fajr, Icons.nightlight),
                  ('Sunrise', times.sunrise, Icons.wb_sunny),
                  ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                  ('Asr', times.asr, Icons.wb_cloudy),
                  ('Sunset', times.sunset, Icons.wb_twilight),
                  ('Maghrib', times.maghrib, Icons.brightness_3),
                  ('Isha', times.isha, Icons.dark_mode),
                ];

                // Step 7: Highlight the next prayer
                final now = DateTime.now();
                final nowMinutes = now.hour * 60 + now.minute;

                String? nextPrayer;
                int? remainingMinutes;

                for (final (name, time, _) in rows) {
                  final parts = time.split(':');

                  if (parts.length != 2) continue;

                  final h = int.tryParse(parts[0]);
                  final m = int.tryParse(parts[1]);

                  if (h == null || m == null) continue;

                  final prayerMinutes = h * 60 + m;

                  if (prayerMinutes > nowMinutes) {
                    nextPrayer = name;
                    remainingMinutes =
                        prayerMinutes - nowMinutes;
                    break;
                  }
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    await _future;
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      if (nextPrayer != null &&
                          remainingMinutes != null)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            '$nextPrayer in ${remainingMinutes ~/ 60}h '
                                '${remainingMinutes % 60}m',
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '${times.gregorianDate} · Malaysia method',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium,
                        ),
                      ),
                      for (final (name, time, icon) in rows)
                        if (name == nextPrayer)
                          Card(
                            color: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: ListTile(
                              leading: Icon(icon),
                              title: Text(name),
                              trailing: Text(
                                time,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          )
                        else
                          ListTile(
                            leading: Icon(icon),
                            title: Text(name),
                            trailing: Text(
                              time,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
