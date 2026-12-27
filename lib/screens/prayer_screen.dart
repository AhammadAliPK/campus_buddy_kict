import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

import 'dart:io';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  final AudioPlayer _player = AudioPlayer();
  String _selectedCity = 'Kuala Lumpur';
  late Future<PrayerTimes> _future;
  String? _pinnedPrayer;
  bool _fajrReminderOn = false;

  @override
  void initState() {
    super.initState();
    _loadSavedCity();
  }

  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();

    final savedCity = prefs.getString('selectedCity');

    if (!mounted) return;

    setState(() {
      if (savedCity != null) {
        _selectedCity = savedCity;
      }

      _future = _service.fetchPrayerTimes(_selectedCity);
    });
  }

  Future<void> _reload() async {
    final future = _service.fetchPrayerTimes(_selectedCity);

    setState(() {
      _future = future;
    });

    try {
      await future;

      if (!mounted) return;

      await _player.play(AssetSource('sounds/bell.mp3'));
    } catch (_) {
      // No sound if prayer times fail to load.
    }
  }

  Future<void> _toggleFajrReminder(PrayerTimes times) async {
    if (!_fajrReminderOn) {
      final permissionGranted = await ReminderService.areNotificationsEnabled();

      if (!mounted) return;

      if (!permissionGranted) {
        final settingsPath = Platform.isIOS
            ? 'Settings > Notifications > Campus Buddy KICT'
            : 'Settings > Apps > Campus Buddy KICT > Notifications';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Notifications are disabled. Go to $settingsPath to enable them.',
            ),
            duration: const Duration(seconds: 5),
          ),
        );
        return;
      }
    }

    if (_fajrReminderOn) {
      await ReminderService.cancel(4311);

      setState(() {
        _fajrReminderOn = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily Fajr reminder disabled')),
      );
    } else {
      final parts = times.fajr.split(':');

      final now = DateTime.now();

      var fajrTime = DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );

      if (!fajrTime.isAfter(now)) {
        fajrTime = fajrTime.add(const Duration(days: 1));
      }

      await ReminderService.scheduleDaily(
        4311,
        'Fajr Reminder',
        'Fajr at ${times.fajr}',
        fajrTime,
      );

      setState(() {
        _fajrReminderOn = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Daily Fajr reminder set for ${times.fajr}')),
      );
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
        title: Text('Prayer times · $_selectedCity'),
        actions: [
          IconButton(
            tooltip: _fajrReminderOn
                ? 'Turn off daily Fajr reminder'
                : 'Turn on daily Fajr reminder',
            icon: Icon(
              _fajrReminderOn
                  ? Icons.notifications_active
                  : Icons.notifications_none,
            ),
            onPressed: () async {
              final times = await _future;

              if (!mounted) return;

              await _toggleFajrReminder(times);
            },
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

          final rows = [
            ('Imsak', times.imsak, Icons.nightlight),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Sunset', times.sunset, Icons.wb_sunny),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          if (_pinnedPrayer != null) {
            final pinnedIndex = rows.indexWhere(
              (row) => row.$1 == _pinnedPrayer,
            );

            if (pinnedIndex != -1) {
              final pinned = rows.removeAt(pinnedIndex);
              rows.insert(0, pinned);
            }
          }

          final now = DateTime.now();

          final nextPrayerIndex = rows.indexWhere((row) {
            final parts = row.$2.split(':');
            final prayerTime = DateTime(
              now.year,
              now.month,
              now.day,
              int.parse(parts[0]),
              int.parse(parts[1]),
            );

            return prayerTime.isAfter(now);
          });

          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: DropdownButtonFormField<String>(
                    value: _selectedCity,
                    decoration: const InputDecoration(
                      labelText: 'Select City',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Kuala Lumpur',
                        child: Text('Kuala Lumpur'),
                      ),
                      DropdownMenuItem(
                        value: 'Kuantan',
                        child: Text('Kuantan'),
                      ),
                      DropdownMenuItem(
                        value: 'Kuala Terengganu',
                        child: Text('Kuala Terengganu'),
                      ),
                    ],
                    onChanged: (city) async {
                      if (city == null) return;

                      setState(() {
                        _selectedCity = city;
                        _future = _service.fetchPrayerTimes(city);
                      });

                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('selectedCity', city);
                    },
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text(
                        '${times.gregorianDate} · Malaysia method',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (nextPrayerIndex >= 0) ...[
                        const SizedBox(height: 6),
                        Builder(
                          builder: (context) {
                            final parts = rows[nextPrayerIndex].$2.split(':');
                            final nextTime = DateTime(
                              now.year,
                              now.month,
                              now.day,
                              int.parse(parts[0]),
                              int.parse(parts[1]),
                            );
                            final difference = nextTime.difference(now);

                            return Text(
                              '${rows[nextPrayerIndex].$1} in '
                              '${difference.inHours}h '
                              '${difference.inMinutes % 60}m',
                              style: Theme.of(context).textTheme.bodyMedium,
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),

                for (int i = 0; i < rows.length; i++)
                  if (rows[i].$1 == _pinnedPrayer)
                    Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: ListTile(
                        leading: Icon(rows[i].$3),
                        title: Text(rows[i].$1),
                        trailing: Text(
                          rows[i].$2,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                    )
                  else
                    Dismissible(
                      key: ValueKey(rows[i].$1),
                      direction: DismissDirection.startToEnd,
                      background: Container(
                        color: Colors.green,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: 20),
                        child: const Icon(Icons.push_pin, color: Colors.white),
                      ),
                      onDismissed: (_) {
                        setState(() {
                          _pinnedPrayer = rows[i].$1;
                        });
                      },
                      child: Card(
                        color: i == nextPrayerIndex
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                        child: ListTile(
                          leading: Icon(rows[i].$3),
                          title: Text(rows[i].$1),
                          trailing: Text(
                            rows[i].$2,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
