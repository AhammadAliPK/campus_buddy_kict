import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart'; // <- ADD
import 'package:campus_buddy_kict/services/reminder_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});
  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  final AudioPlayer player = AudioPlayer();
  bool _fajrReminderOn = false;
  late Future<PrayerTimes> _future;
  String _selectedCity = 'Kuala Lumpur';
  final List<String> _pinnedPrayers = [];
  final Map<String, int> _pinVersions = {};

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes(_selectedCity);
    _loadSavedCity();
  }

  Future<void> _reload() async {
    final future = _service.fetchKlTimes(_selectedCity);

    setState(() {
      _future = future;
    });

    try {
      await future;
      debugPrint('Prayer times loaded successfully');

      await player.play(AssetSource('sounds/bell.mp3'));

      debugPrint('Chime playback started');
    } catch (e) {
      debugPrint('Chime or loading error: $e');
    }
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();

    final savedCity = prefs.getString('selectedCity');

    if (savedCity != null && mounted) {
      setState(() {
        _selectedCity = savedCity;
        _future = _service.fetchKlTimes(_selectedCity);
      });
    }
  }

  int _getNextPrayerIndex(List<(String, String, IconData)> rows) {
    final now = DateTime.now();

    for (int i = 0; i < rows.length; i++) {
      final time = rows[i].$2;
      final parts = time.split(':');

      final h = int.parse(parts[0]);
      final m = int.parse(parts[1]);

      final prayerTime = DateTime(now.year, now.month, now.day, h, m);

      if (prayerTime.isAfter(now)) {
        return i;
      }
    }

    return -1;
  }

  String _getCountdown(List<(String, String, IconData)> rows) {
    final now = DateTime.now();

    for (final row in rows) {
      final parts = row.$2.split(':');

      final h = int.parse(parts[0]);
      final m = int.parse(parts[1]);

      final prayerTime = DateTime(now.year, now.month, now.day, h, m);

      if (prayerTime.isAfter(now)) {
        final difference = prayerTime.difference(now);

        final hours = difference.inHours;
        final minutes = difference.inMinutes % 60;

        return '${row.$1} in ${hours}h ${minutes}m';
      }
    }

    return 'No more prayers today';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_selectedCity'),
        actions: [
          IconButton(
            tooltip: 'Daily Fajr reminder',
            icon: Icon(
              _fajrReminderOn
                  ? Icons.notifications_active
                  : Icons.notifications_none,
            ),
            onPressed: () async {
              if (_fajrReminderOn) {
                await ReminderService.cancel(ReminderService.fajrReminderId);

                if (!mounted) return;

                setState(() {
                  _fajrReminderOn = false;
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Daily Fajr reminder turned off'),
                  ),
                );
              } else {
                try {
                  final permissionGranted =
                      await ReminderService.areNotificationsEnabled();

                  if (!permissionGranted) {
                    if (!mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Notifications are disabled. Go to Settings > Apps > Campus Buddy KICT > Notifications to enable them.',
                        ),
                      ),
                    );

                    return;
                  }
                  final times = await _future;

                  await ReminderService.scheduleDailyFajr(times.fajr);

                  if (!mounted) return;

                  setState(() {
                    _fajrReminderOn = true;
                  });

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Daily Fajr reminder set for ${times.fajr}',
                      ),
                    ),
                  );
                } catch (e) {
                  debugPrint('Could not schedule Fajr reminder: $e');
                }
              }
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
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Sunset', times.sunset, Icons.wb_sunny_outlined),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          final nextPrayerIndex = _getNextPrayerIndex(rows);
          final pinnedRows = rows
              .where((row) => _pinnedPrayers.contains(row.$1))
              .toList();

          final otherRows = rows
              .where((row) => !_pinnedPrayers.contains(row.$1))
              .toList();

          final orderedRows = [...pinnedRows, ...otherRows];

          return RefreshIndicator(
            onRefresh: _reload,

            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate} · Today in $_selectedCity',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(12),
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCity,
                    decoration: const InputDecoration(
                      labelText: 'Select city',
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
                        value: 'Johor Bahru',
                        child: Text('Johor Bahru'),
                      ),
                    ],
                    onChanged: (city) async {
                      if (city == null) return;

                      setState(() {
                        _selectedCity = city;
                        _future = _service.fetchKlTimes(_selectedCity);
                      });

                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('selectedCity', city);
                    },
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Text(
                    _getCountdown(rows),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),

                for (final row in orderedRows)
                  Dismissible(
                    key: ValueKey('${row.$1}_${_pinVersions[row.$1] ?? 0}'),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      color: Colors.amber.shade200,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 20),
                      child: const Row(
                        children: [
                          Icon(Icons.push_pin),
                          SizedBox(width: 8),
                          Text('Pin to top'),
                        ],
                      ),
                    ),
                    onDismissed: (_) {
                      setState(() {
                        _pinnedPrayers.remove(row.$1);
                        _pinnedPrayers.insert(0, row.$1);

                        _pinVersions[row.$1] = (_pinVersions[row.$1] ?? 0) + 1;
                      });
                    },
                    child: Card(
                      color:
                          rows.indexWhere(
                                (originalRow) => originalRow.$1 == row.$1,
                              ) ==
                              nextPrayerIndex
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      child: ListTile(
                        leading: Icon(row.$3),
                        title: Row(
                          children: [
                            Text(row.$1),
                            if (_pinnedPrayers.contains(row.$1)) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.push_pin, size: 16),
                            ],
                          ],
                        ),
                        trailing: Text(
                          row.$2,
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
